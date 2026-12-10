# frozen_string_literal: true

require "open3"
require "tmpdir"

module Rawfeed
  module AI
    # Runs an AI coding CLI in non-interactive mode and returns its final answer.
    # The agent gets no tools: rawfeed sends everything in the message and writes the files itself.
    module Agents
      class Error < StandardError; end

      NAMES = %w[claude codex opencode].freeze

      INSTALL = {
        "claude" => "https://code.claude.com/docs",
        "codex" => "https://developers.openai.com/codex/cli",
        "opencode" => "https://opencode.ai/docs"
      }.freeze

      OPENCODE_MESSAGE = "Follow the instructions in the attached file. Reply only with the translated file " \
                         "between the RAWFEED_TRANSLATION markers. Do not use tools."

      # True when the executable is on the PATH.
      def self.available?(name)
        ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).any? do |dir|
          path = File.join(dir, name)
          File.file?(path) && File.executable?(path)
        end
      end

      # Sends `message` (with `instructions` as the system prompt where the CLI supports it) and
      # returns the text of the final answer. Raises Error when the CLI fails.
      def self.call(name, instructions:, message:, model: nil)
        Dir.mktmpdir("rawfeed-ai") do |dir|
          argv, stdin, output = command(name, instructions: instructions, message: message, model: model, dir: dir)
          out, err, status = Open3.capture3(*argv, stdin_data: stdin.to_s)
          answer = output && File.file?(output) ? File.read(output, encoding: "UTF-8") : out
          unless status.success?
            detail = [err, out].map(&:to_s).map(&:strip).reject(&:empty?).first.to_s
            raise Error, "#{name} exited with status #{status.exitstatus}: #{detail.lines.last(5).join.strip}"
          end
          answer.to_s
        end
      rescue Errno::ENOENT
        raise Error, "#{name} was not found on the PATH"
      end

      # [argv, stdin, file with the final answer (or nil to use stdout)]
      def self.command(name, instructions:, message:, model:, dir:)
        case name
        when "claude"
          # --system-prompt replaces the agentic default prompt; --tools "" removes every built-in tool.
          argv = ["claude", "-p", "--output-format", "text", "--system-prompt", instructions,
                  "--tools", "", "--disallowedTools", "mcp__*"]
          argv += ["--model", model] if model
          [argv, message, nil]
        when "codex"
          output = File.join(dir, "answer.md")
          argv = ["codex", "exec", "--sandbox", "read-only", "--skip-git-repo-check", "--ephemeral",
                  "--output-last-message", output]
          argv += ["--model", model] if model
          argv << "-"
          [argv, "#{instructions}\n\n#{message}", output]
        when "opencode"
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
