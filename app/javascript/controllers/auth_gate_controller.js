import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["message", "dialog"]
  static values = { defaultMessage: String }

  connect() {
    this.boundDelegatedClick = this.handleDelegatedClick.bind(this)
    this.boundKeydown = this.handleKeydown.bind(this)
    this.boundCustomOpen = this.handleCustomOpen.bind(this)

    document.addEventListener("click", this.boundDelegatedClick)
    document.addEventListener("keydown", this.boundKeydown)
    window.addEventListener("ra:auth-gate", this.boundCustomOpen)
  }

  disconnect() {
    document.removeEventListener("click", this.boundDelegatedClick)
    document.removeEventListener("keydown", this.boundKeydown)
    window.removeEventListener("ra:auth-gate", this.boundCustomOpen)
  }

  handleDelegatedClick(event) {
    const trigger = event.target.closest("[data-auth-gate]")
    if (!trigger) return

    event.preventDefault()
    event.stopPropagation()
    const customMsg = trigger.dataset.authGateMessage
    this.open(customMsg)
  }

  handleCustomOpen(event) {
    this.open(event.detail?.message)
  }

  handleKeydown(event) {
    if (event.key === "Escape" && !this.element.hidden) {
      this.close()
    }
  }

  open(customMessage = null) {
    if (this.hasMessageTarget) {
      this.messageTarget.textContent = customMessage || this.defaultMessageValue || ""
    }
    this.element.hidden = false
    this.element.style.display = "flex"
    this.element.setAttribute("aria-hidden", "false")
    document.body.style.overflow = "hidden"
  }

  close() {
    this.element.hidden = true
    this.element.style.display = "none"
    this.element.setAttribute("aria-hidden", "true")
    document.body.style.overflow = ""
  }
}
