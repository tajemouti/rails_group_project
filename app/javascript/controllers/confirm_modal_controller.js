import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["title", "message", "confirmBtn", "cancelBtn"]

  connect() {
    this.resolver = null
    this.onKeydown = (e) => {
      if (e.key === "Escape" && this.resolver) this.cancel()
    }
    window.__raConfirm = (message) => this.open(message)
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
    if (window.__raConfirm) delete window.__raConfirm
  }

  open(message) {
    if (this.hasMessageTarget) this.messageTarget.textContent = message || ""
    this.element.hidden = false
    this.element.style.display = "flex"
    this.element.setAttribute("aria-hidden", "false")
    window.requestAnimationFrame(() => {
      if (this.hasConfirmBtnTarget) this.confirmBtnTarget.focus()
    })

    return new Promise((resolve) => {
      this.resolver = resolve
    })
  }

  confirm() {
    this.finish(true)
  }

  cancel() {
    this.finish(false)
  }

  finish(result) {
    this.element.style.display = "none"
    this.element.hidden = true
    this.element.setAttribute("aria-hidden", "true")
    const resolve = this.resolver
    this.resolver = null
    if (resolve) resolve(result)
  }
}
