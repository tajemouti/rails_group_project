import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["select", "customWrap", "customInput"]

  connect() {
    this.sync()
  }

  toggle() {
    this.sync()
    if (this.selectTarget.value === "__custom__" && this.hasCustomInputTarget) {
      this.customInputTarget.focus()
    }
  }

  sync() {
    if (!this.hasSelectTarget || !this.hasCustomWrapTarget) return
    const isCustom = this.selectTarget.value === "__custom__"
    this.customWrapTarget.classList.toggle("hidden", !isCustom)
    if (this.hasCustomInputTarget) {
      this.customInputTarget.required = isCustom
    }
  }
}
