# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"

module Rawfeed
  module AI
    # Runs an AI coding CLI (Claude Code, Codex or OpenCode) in non-interactive mode and returns its
    # final answer. The agent gets no tools: rawfeed sends everything in the message and writes the
    # files itself. Also knows the default (light) model of each CLI, lists the models, checks the login
    # and tells a spent quota or a missing login apart from other failures.
    module Agents
      # kind: :quota (usage limit reached), :auth (not logged in) or :other.
      class Error < StandardError
        attr_reader :kind

        def initialize(message, kind = :other)
          super(message)
          @kind = kind
        end
      end

      NAMES = %w[claude codex opencode].freeze
      TITLES = { "claude" => "Claude Code", "codex" => "Codex", "opencode" => "OpenCode" }.freeze

      INSTALL = {
        "claude" => "https://code.claude.com/docs",
        "codex" => "https://developers.openai.com/codex/cli",
        "opencode" => "https://opencode.ai/docs"
      }.freeze

      LOGIN = { "claude" => "claude auth login", "codex" => "codex login", "opencode" => "opencode auth login" }.freeze

      EFFORTS = %w[low medium high].freeze
      DEFAULT_EFFORT = "medium"

      # Claude Code has no command that lists the models; these aliases always point to the latest one.
      CLAUDE_MODELS = [
        { id: "haiku", note: "fastest and cheapest (default)" },
        { id: "sonnet", note: "balanced" },
        { id: "opus", note: "most capable" },
        { id: "fable", note: "most capable, highest cost" }
      ].freeze
      CLAUDE_DEFAULT = "haiku"
      # Used when the Codex catalog cannot be read.
      CODEX_DEFAULT = "gpt-6-luna"

      QUOTA = Regexp.union(
        /usage limit/i, /limit reached/i, /reached your (?:usage )?limit/i, /hit your (?:usage )?limit/i,
        /quota/i, /rate[ _-]?limit/i, /too many requests/i, /\b429\b/, /credit balance/i,
        /insufficient (?:balance|credits?|funds)/i, /out of credits/i
      )
      AUTH = Regexp.union(
        /not logged in/i, %r{please (?:run )?/?login}i, /claude auth login|codex login|opencode auth login/i,
        /\b401\b/, /unauthori[sz]ed/i, /authentication (?:failed|required|error)/i, /invalid api key/i,
        /missing api key/i, /no api key/i, /not authenticated/i, /login required/i
      )

      OPENCODE_MESSAGE = "Follow the instructions in the attached file. Reply only with the translated file " \
                         "between the RAWFEED_TRANSLATION markers. Do not use tools."

      # True when the executable is on the PATH.
      def self.available?(name)
        ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).any? do |dir|
          path = File.join(dir, name)
          File.file?(path) && File.executable?(path)
        end
      end

      # [stdout, stderr, success?], or nil when the program cannot run.
      def self.capture(*argv)
        out, err, status = Open3.capture3(*argv)
        [out.to_s, err.to_s, status.success?]
      rescue Errno::ENOENT, Errno::EACCES
        nil
      end

      # The models of an agent: [{ id:, note:, free: }], or nil when the list cannot be read.
      def self.models(name)
        case name
        when "claude" then CLAUDE_MODELS.map { |model| model.merge(free: false) }
        when "codex" then codex_models
        when "opencode" then opencode_models
        end
      end

      def self.codex_models
        out, _err, ok = capture("codex", "debug", "models")
        return nil unless ok

        list = JSON.parse(out)
        list = list["models"] if list.is_a?(Hash)
        list.select { |model| model.is_a?(Hash) && model["slug"] && model["visibility"].to_s != "hide" }
            .sort_by { |model| model["priority"].to_i }
            .map do |model|
              efforts = Array(model["supported_reasoning_levels"]).map { |level| level["effort"] } & EFFORTS
              note = [model["display_name"], ("effort: #{efforts.join(', ')}" if efforts.any?)].compact.join(" - ")
              { id: model["slug"], note: note, free: false }
            end
      rescue JSON::ParserError, TypeError, NoMethodError
        nil
      end

      def self.opencode_models
        out, _err, ok = capture("opencode", "models")
        return nil unless ok

        ids = out.lines.map(&:strip).select { |line| line.match?(%r{\A[\w.@-]+/\S+\z}) }
        return nil if ids.empty?

        ids.map { |id| { id: id, note: (free_model?(id) ? "free" : nil), free: free_model?(id) } }
      end

      def self.free_model?(id)
        id.to_s.match?(/-free\z/)
      end

      # The light model used when --model is not given, or nil when there is none (OpenCode without a free model).
      def self.default_model(name)
        case name
        when "claude" then CLAUDE_DEFAULT
        when "codex"
          luna = Array(codex_models).find { |model| model[:id].include?("luna") }
          luna ? luna[:id] : CODEX_DEFAULT
        when "opencode"
          Array(opencode_models).find { |model| model[:free] }&.fetch(:id)
        end
      end

      # true, false, or nil when it cannot be known (the run itself will tell).
      def self.logged_in?(name, model = nil)
        case name
        when "claude"
          return true if env?("ANTHROPIC_API_KEY")

          out, = capture("claude", "auth", "status")
          return nil unless out

          JSON.parse(out)["loggedIn"] == true
        when "codex"
          return true if env?("CODEX_API_KEY") || env?("OPENAI_API_KEY")

          result = capture("codex", "login", "status")
          result && result[2]
        when "opencode"
          return true if free_model?(model) # the free models of OpenCode need no account

          provider = model.to_s.split("/").first.to_s
          out, = capture("opencode", "auth", "list")
          return nil if out.nil? || provider.empty?

          out.downcase.include?(provider.downcase)
        end
      rescue JSON::ParserError
        nil
      end

      def self.env?(name)
        !ENV[name].to_s.strip.empty?
      end

      # :quota, :auth or :other, from the output of a failed run.
      def self.classify(text)
        return :quota if text.match?(QUOTA)
        return :auth if text.match?(AUTH)

        :other
      end

      # Sends `message` (with `instructions` as the system prompt where the CLI supports it) and
      # returns the text of the final answer. Raises Error when the CLI fails.
      def self.call(name, instructions:, message:, model: nil, effort: nil)
        Dir.mktmpdir("rawfeed-ai") do |dir|
          argv, stdin, output = command(name, instructions: instructions, message: message, model: model,
                                              effort: effort, dir: dir)
          out, err, status = Open3.capture3(*argv, stdin_data: stdin.to_s)
          answer = output && File.file?(output) ? File.read(output, encoding: "UTF-8") : out
          unless status.success?
            detail = [err, out].map(&:to_s).map(&:strip).reject(&:empty?).join("\n")
            short = detail.lines.last(5).join.strip
            raise Error.new("#{name} exited with status #{status.exitstatus}: #{short}", classify(detail))
          end
          answer.to_s
        end
      rescue Errno::ENOENT
        raise Error, "#{name} was not found on the PATH"
      end

      # [argv, stdin, file with the final answer (or nil to use stdout)]
      def self.command(name, instructions:, message:, model:, dir:, effort: nil)
        case name
        when "claude"
          # --system-prompt replaces the agentic default prompt; --tools "" removes every built-in tool.
          argv = ["claude", "-p", "--output-format", "text", "--system-prompt", instructions,
                  "--tools", "", "--disallowedTools", "mcp__*"]
          argv += ["--model", model] if model
          argv += ["--effort", effort] if effort
          [argv, message, nil]
        when "codex"
          output = File.join(dir, "answer.md")
          argv = ["codex", "exec", "--sandbox", "read-only", "--skip-git-repo-check", "--ephemeral",
                  "--output-last-message", output]
          argv += ["--model", model] if model
          argv += ["-c", "model_reasoning_effort=\"#{effort}\""] if effort
          argv << "-"
          [argv, "#{instructions}\n\n#{message}", output]
        when "opencode"
          # The effort is not passed: many OpenCode models have no reasoning levels.
          request = File.join(dir, "request.md")
          File.write(request, "#{instructions}\n\n#{message}")
          argv = ["opencode", "run", "--agent", "plan", "--file", request]
          argv += ["--model", model] if model
          argv << OPENCODE_MESSAGE
          [argv, nil, nil]
        else
          raise Error, "unknown agent #{name.inspect}; use one of: #{NAMES.join(', ')}"
        end
      end
    end
  end
end
