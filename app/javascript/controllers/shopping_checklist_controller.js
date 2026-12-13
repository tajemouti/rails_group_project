import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    storageKey: { type: String, default: "recipe_atelier_shopping_checked" },
    title: { type: String, default: "Shopping List" },
    totalLabel: { type: String, default: "Estimated Total" },
    totalCost: { type: String, default: "0 DH" },
    purchasedTemplate: { type: String, default: "%{done} / %{total}" },
    copiedMessage: { type: String, default: "Copied!" },
    restockUrl: { type: String, default: "/foods/restock" }
  }

  static targets = ["checkbox", "progressText", "progressBar", "remainingCost", "missingCount", "toast"]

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

  async restockPantry(event) {
    event.preventDefault()
    const btn = event.currentTarget
    const checked = this.checkboxTargets.filter((cb) => cb.checked)
    const selected = checked.length > 0 ? checked : this.checkboxTargets
    if (selected.length === 0) return

    const items = selected.map((cb) => {
      let translations = {}
      try { translations = JSON.parse(cb.dataset.itemTranslations || "{}") } catch (_) {}
      return {
        name: cb.dataset.itemBaseName || cb.dataset.itemName,
        quantity: parseInt(cb.dataset.itemMissingQty || "1", 10),
        measurement_unit: cb.dataset.itemBaseUnit || "pcs",
        unit_price: parseInt(cb.dataset.itemUnitPrice || "0", 10),
        translations
      }
    })

    btn.disabled = true
    try {
      const csrf = document.querySelector("meta[name='csrf-token']")?.content || ""
      const res = await fetch(this.restockUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrf
        },
        body: JSON.stringify({ items }),
        credentials: "same-origin"
      })
      const data = await res.json().catch(() => ({}))
      if (res.ok) {
        try { localStorage.removeItem(this.storageKeyValue) } catch (_) {}
        this.showToast(data.message || "Added purchased items to Pantry!")
        window.setTimeout(() => window.location.reload(), 900)
      }
    } finally {
      btn.disabled = false
    }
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
    const liveTotal = this.hasRemainingCostTarget ? this.remainingCostTarget.textContent.trim() : this.totalCostValue
    lines.push("", `💰 ${this.totalLabelValue}: ${liveTotal}`)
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
    const remaining = Math.max(0, total - checked)
    const pct = total > 0 ? Math.round((checked / total) * 100) : 100

    if (this.hasMissingCountTarget) {
      this.missingCountTarget.textContent = String(remaining)
    }
    if (this.hasProgressTextTarget) {
      this.progressTextTarget.textContent = this.purchasedTemplateValue
        .replace("%{done}", checked)
        .replace("%{total}", total)
    }
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${pct}%`
    }
    if (this.hasRemainingCostTarget) {
      const remainingMad = this.checkboxTargets
        .filter((cb) => !cb.checked)
        .reduce((sum, cb) => sum + parseFloat(cb.dataset.itemPriceMad || "0"), 0)
      this.remainingCostTarget.textContent = this.formatCurrency(remainingMad)
    }
  }

  formatCurrency(madAmount) {
    const cfg = window.__appCurrency || { code: "MAD", symbol: "DH", rate: 1.0, suffix: true }
    const isMad = cfg.code === "MAD"
    const converted = madAmount * (cfg.rate || 1.0)
    const rounded = isMad ? Math.round(converted) : Math.round(converted * 100) / 100
    const formatted = Number.isInteger(rounded)
      ? String(rounded)
      : rounded.toFixed(2).replace(/\.?0+$/, "")
    return cfg.suffix ? `${formatted} ${cfg.symbol}` : `${cfg.symbol}${formatted}`
  }

  showToast(message) {
    if (!this.hasToastTarget) return
    this.toastTarget.textContent = message
    this.toastTarget.classList.remove("hidden")
    window.setTimeout(() => this.toastTarget.classList.add("hidden"), 2800)
  }
}
