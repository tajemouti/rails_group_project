import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["checkbox", "progressText", "progressBar"]

  connect() {
    this.update()
  }

  toggle(event) {
    const cb = event.currentTarget
    const row = cb.closest("tr, [data-shopping-row]")
    if (row) {
      row.classList.toggle("opacity-55", cb.checked)
      row.classList.toggle("line-through", cb.checked)
    }
    this.update()
  }

  update() {
    const total = this.checkboxTargets.length
    const checked = this.checkboxTargets.filter((cb) => cb.checked).length
    const pct = total > 0 ? Math.round((checked / total) * 100) : 100

    if (this.hasProgressTextTarget) {
      this.progressTextTarget.textContent = `${checked}/${total} (${pct}%)`
    }
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${pct}%`
    }
  }
}
