import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    storageKey: { type: String, default: "recipe_atelier_shopping_checked" },
    title: { type: String, default: "Shopping List" },
    totalLabel: { type: String, default: "Estimated Total" },
    totalCost: { type: String, default: "$0" },
    purchasedTemplate: { type: String, default: "%{done} / %{total}" },
    copiedMessage: { type: String, default: "Copied!" }
  }

  static targets = ["checkbox", "progressText", "progressBar", "toast"]

  connect() {
    this.restoreState()
    this.update()
  }

  toggle(event) {
    this.applyRowStyle(event.currentTarget)
    this.saveState()
    this.update()
  }

  clearChecked() {
    this.checkboxTargets.forEach((cb) => {
      cb.checked = false
      this.applyRowStyle(cb)
    })
    this.saveState()
    this.update()
  }

  async copyList() {
    const text = this.buildFormattedText()
    try {
      await navigator.clipboard.writeText(text)
      this.showToast(this.copiedMessageValue)
    } catch (_) {
      this.showToast(this.copiedMessageValue)
    }
  }

  async shareWhatsApp() {
    const text = this.buildFormattedText()
    if (navigator.share) {
      try {
        await navigator.share({ title: this.titleValue, text })
        return
      } catch (_) {}
    }
    window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener,noreferrer")
  }

  buildFormattedText() {
    const lines = [`🛒 ${this.titleValue}`, ""]
    this.checkboxTargets.forEach((cb) => {
      const mark = cb.checked ? "✅" : "⬜"
      const name = cb.dataset.itemName || ""
      const qty = cb.dataset.itemQty || ""
      const cost = cb.dataset.itemCost || ""
      lines.push(`${mark} ${name} — ${qty} (${cost})`)
    })
    lines.push("", `💰 ${this.totalLabelValue}: ${this.totalCostValue}`)
    return lines.join("\n")
  }

  applyRowStyle(cb) {
    const row = cb.closest("tr, [data-shopping-row]")
    if (!row) return
    row.classList.toggle("opacity-55", cb.checked)
    row.classList.toggle("line-through", cb.checked)
  }

  restoreState() {
    try {
      const saved = JSON.parse(localStorage.getItem(this.storageKeyValue) || "[]")
      const set = new Set(Array.isArray(saved) ? saved : [])
      this.checkboxTargets.forEach((cb) => {
        if (set.has(cb.dataset.itemKey)) {
          cb.checked = true
          this.applyRowStyle(cb)
        }
      })
    } catch (_) {}
  }

  saveState() {
    try {
      const keys = this.checkboxTargets.filter((cb) => cb.checked).map((cb) => cb.dataset.itemKey)
      localStorage.setItem(this.storageKeyValue, JSON.stringify(keys))
    } catch (_) {}
  }

  update() {
    const total = this.checkboxTargets.length
    const checked = this.checkboxTargets.filter((cb) => cb.checked).length
    const pct = total > 0 ? Math.round((checked / total) * 100) : 100

    if (this.hasProgressTextTarget) {
      this.progressTextTarget.textContent = this.purchasedTemplateValue
        .replace("%{done}", checked)
        .replace("%{total}", total)
    }
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${pct}%`
    }
  }

  showToast(message) {
    if (!this.hasToastTarget) return
    this.toastTarget.textContent = message
    this.toastTarget.classList.remove("hidden")
    window.setTimeout(() => this.toastTarget.classList.add("hidden"), 2400)
  }
}
