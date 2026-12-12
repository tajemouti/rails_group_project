import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    baseServings: { type: Number, default: 4 },
    basePrep: { type: Number, default: 15 },
    baseCook: { type: Number, default: 20 },
    currencyCode: { type: String, default: "MAD" },
    currencySymbol: { type: String, default: "DH" },
    currencyRate: { type: Number, default: 1.0 },
    currencySuffix: { type: Boolean, default: true },
    minutesLabel: { type: String, default: "min" }
  }

  static targets = [
    "servingsDisplay",
    "quantity",
    "linePrice",
    "totalCost",
    "prepTime",
    "cookTime",
    "totalTime",
    "cookModeBtn",
    "cookModeLabel",
    "checkItem",
    "progressDisplay"
  ]

  connect() {
    this.currentServings = Math.max(1, this.baseServingsValue || 4)
    this.cookModeActive = false
    this.renderScaledState(false)
    this.updateProgress()
  }

  linePriceTargetConnected() {
    this.renderScaledState(false)
  }

  linePriceTargetDisconnected() {
    this.renderScaledState(false)
  }

  checkItemTargetConnected() {
    this.updateProgress()
  }

  checkItemTargetDisconnected() {
    this.updateProgress()
  }

  increment() {
    if (this.currentServings < 24) {
      this.currentServings += 1
      this.renderScaledState(true)
    }
  }

  decrement() {
    if (this.currentServings > 1) {
      this.currentServings -= 1
      this.renderScaledState(true)
    }
  }

  resetServings() {
    this.currentServings = Math.max(1, this.baseServingsValue || 4)
    this.renderScaledState(true)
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

  renderScaledState(pulse = false) {
    const baseServings = Math.max(1, this.baseServingsValue || 4)
    const ratio = this.currentServings / baseServings

    if (this.hasServingsDisplayTarget) {
      this.servingsDisplayTarget.textContent = this.currentServings
    }

    this.quantityTargets.forEach((el) => {
      const baseQty = parseFloat(el.dataset.baseQuantity || "0")
      el.textContent = this.formatNumber(baseQty * ratio)
    })

    let totalMad = 0
    this.linePriceTargets.forEach((el) => {
      const baseMad = parseFloat(el.dataset.basePriceMad || "0")
      const scaledMad = baseMad * ratio
      el.textContent = this.formatCurrency(scaledMad)
      if (el.dataset.mainIngredient === "true") {
        totalMad += scaledMad
      }
    })

    if (this.hasTotalCostTarget) {
      this.totalCostTarget.textContent = this.formatCurrency(totalMad)
      if (pulse) this.pulseEl(this.totalCostTarget)
    }

    const scaledPrep = this.basePrepValue > 0
      ? Math.max(1, Math.round(this.basePrepValue * (1 + (ratio - 1) * 0.35)))
      : 0
    const scaledCook = this.baseCookValue > 0
      ? Math.max(1, Math.round(this.baseCookValue * (1 + (ratio - 1) * 0.15)))
      : 0
    const scaledTotal = scaledPrep + scaledCook

    if (this.hasPrepTimeTarget) {
      this.prepTimeTarget.textContent = `${scaledPrep} ${this.minutesLabelValue}`
      if (pulse) this.pulseEl(this.prepTimeTarget)
    }
    if (this.hasCookTimeTarget) {
      this.cookTimeTarget.textContent = `${scaledCook} ${this.minutesLabelValue}`
      if (pulse) this.pulseEl(this.cookTimeTarget)
    }
    if (this.hasTotalTimeTarget) {
      this.totalTimeTarget.textContent = `${scaledTotal} ${this.minutesLabelValue}`
      if (pulse) this.pulseEl(this.totalTimeTarget)
    }

    this.element.querySelectorAll("[data-multiplier-input]").forEach((input) => {
      input.value = ratio.toFixed(2)
    })
  }

  pulseEl(el) {
    el.classList.add("scale-105", "transition-transform", "duration-150")
    window.setTimeout(() => el.classList.remove("scale-105"), 180)
  }

  formatCurrency(madAmount) {
    const cfg = window.__appCurrency || {
      code: this.currencyCodeValue,
      symbol: this.currencySymbolValue,
      rate: this.currencyRateValue,
      suffix: this.currencySuffixValue
    }
    const isMad = cfg.code === "MAD"
    const converted = madAmount * (cfg.rate || 1.0)
    const rounded = isMad ? Math.round(converted) : Math.round(converted * 100) / 100
    const formatted = Number.isInteger(rounded)
      ? String(rounded)
      : rounded.toFixed(2).replace(/\.?0+$/, "")
    return cfg.suffix ? `${formatted} ${cfg.symbol}` : `${cfg.symbol}${formatted}`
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
