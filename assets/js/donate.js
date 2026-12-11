---
---

{%- include assigned -%}

document.addEventListener("DOMContentLoaded", () => {
  const donation = document.getElementById("donation");
  if (! donation) return;


  document.querySelectorAll(".donation__btn--copy").forEach(btn => {
    btn.addEventListener("click", function() {
      navigator.clipboard.writeText(this.dataset.copy).then(() => {
        this.innerText = {{ donate.copy_button.clicked | jsonify }};
        setTimeout(() => this.innerText = {{ donate.copy_button.text | jsonify }}, 2000);
      }).catch(() => {
        // Clipboard blocked (permissions or insecure context). The address stays on the page to copy by hand.
      });
    });
  });

  // QR MODAL
  const qrModal = document.getElementById('qrModal');
  const qrModalImg = document.getElementById('qrModalImg');

  document.querySelectorAll(".clickable-qr").forEach(img => {
    img.addEventListener("click", function() {
      if (qrModalImg) {
        qrModalImg.src = this.dataset.qr;
        qrModalImg.alt = this.alt || '';
      }
    });
  });
});
