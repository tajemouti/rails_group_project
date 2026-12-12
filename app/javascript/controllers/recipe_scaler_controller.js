import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    baseServings: { type: Number, default: 4 }
  }

  static targets = [
    "servingsDisplay",
    "quantity",
    "cookModeBtn",
    "cookModeLabel",
    "checkItem",
    "progressDisplay"
  ]

  connect() {
    this.currentServings = Math.max(1, this.baseServingsValue || 4)
    this.cookModeActive = false
    this.renderScaledQuantities()
    this.updateProgress()
  }

  increment() {
    if (this.currentServings < 24) {
      this.currentServings += 1
      this.renderScaledQuantities()
    }
  }

  decrement() {
    if (this.currentServings > 1) {
      this.currentServings -= 1
      this.renderScaledQuantities()
    }
  }

  resetServings() {
    this.currentServings = Math.max(1, this.baseServingsValue || 4)
    this.renderScaledQuantities()
  }

  toggleCookMode() {
    this.cookModeActive = !this.cookModeActive
    this.element.classList.toggle("cook-mode-active", this.cookModeActive)
    if (this.hasCookModeBtnTarget) {
      this.cookModeBtnTarget.setAttribute("aria-pressed", String(this.cookModeActive))
    }
    if (this.hasCookModeLabelTarget) {
      const activeText = this.cookModeLabelTarget.dataset.activeLabel
      const idleText = this.cookModeLabelTarget.dataset.idleLabel
      this.cookModeLabelTarget.textContent = this.cookModeActive ? activeText : idleText
    }
  }

  toggleCheck(event) {
    const checkbox = event.currentTarget
    const row = checkbox.closest("[data-check-row]")
    if (row) {
      row.classList.toggle("opacity-55", checkbox.checked)
      row.classList.toggle("line-through", checkbox.checked)
    }
    this.updateProgress()
  }

  renderScaledQuantities() {
    const ratio = this.currentServings / Math.max(1, this.baseServingsValue || 4)
    if (this.hasServingsDisplayTarget) {
      this.servingsDisplayTarget.textContent = this.currentServings
    }

    this.quantityTargets.forEach((el) => {
      const baseQty = parseFloat(el.dataset.baseQuantity || "0")
      const scaled = baseQty * ratio
      el.textContent = this.formatNumber(scaled)
    })

    this.element.querySelectorAll("[data-multiplier-input]").forEach((input) => {
      input.value = ratio.toFixed(2)
    })
  }

  updateProgress() {
    if (!this.hasProgressDisplayTarget) return
    const total = this.checkItemTargets.length
    const done = this.checkItemTargets.filter((cb) => cb.checked).length
    const template = this.progressDisplayTarget.dataset.template || "%{done} / %{total}"
    this.progressDisplayTarget.textContent = template
      .replace("%{done}", done)
      .replace("%{total}", total)
  }

  formatNumber(num) {
    const rounded = Math.round(num * 100) / 100
    return Number.isInteger(rounded) ? String(rounded) : rounded.toFixed(1).replace(/\.0$/, "")
  }
}
