document.addEventListener("DOMContentLoaded", () => {
  // Chart.js is loaded by chart-loader.js, which fires "rawfeed:chart-ready" when it is available.
  // Rendering runs now (if Chart.js is already there) and again on that event, once per canvas.
  const renderCharts = () => {
    if (typeof Chart === 'undefined') return;
    const chart_elements = document.querySelectorAll('[id^="chart-"]');
    for (const ctx of chart_elements) {
      if (ctx.dataset.rendered) continue;
      const data = ctx.dataset;
      if (!data || !data.type || !data.labels || !data.data) {
        console.warn('Chart element missing required data attributes — skipping');
        continue;
      }
      ctx.dataset.rendered = '1';

      new Chart(ctx, {
        type: data.type,
        data: {
          labels: data.labels.split(","),
          datasets: [
            {
              label: data.label,
              data: data.data.split(",").map(Number),
              borderColor: data.color,
              backgroundColor: `${data.color}33`,
              fill: true,
              tension: 0.3,
              borderWidth: 2,
              pointRadius: 4,
              pointHoverRadius: 6
            }
          ]
        },
        options: {
          responsive: true,
          plugins: {
            legend: {
              display: true,
              labels: {
                color: "#444444"
              }
            }
          },
          scales: {
            x: {
              ticks: {
                color: "#131313"
              },
              grid: {
                color: "#111111"
              }
            },
            y: {
              ticks: {
                color: "#131313"
              },
              grid: {
                color: "#111111"
              }
            }
          }
        }
      });
    }
  };

  renderCharts();
  window.addEventListener('rawfeed:chart-ready', renderCharts);

});
