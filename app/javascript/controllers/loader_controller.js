import { Controller } from "@hotwired/stimulus"

// Turbo 8 Safe Branded Loader with Render Cold-Start UX
// IMPORTANT: Never listens to turbo:before-fetch-request (prevents stuck overlays on hover prefetches).
export default class extends Controller {
  static targets = ["pill", "overlay", "coldStart", "dismissBtn"]

  connect() {
    this.showTimer = null
    this.coldStartTimer = null
    this.dismissTimer = null

    this.handleVisit = () => this.scheduleShow()
    this.handleSubmitStart = (event) => {
      // Ignore Turbo Frame submissions (they show inline frame states)
      if (event.target && event.target.closest("turbo-frame")) return
      this.scheduleShow()
    }
    this.handleHide = () => this.hide()
    this.handleKeydown = (event) => {
      if (event.key === "Escape") this.hide()
    }

    document.addEventListener("turbo:visit", this.handleVisit)
    document.addEventListener("turbo:submit-start", this.handleSubmitStart)
    document.addEventListener("turbo:load", this.handleHide)
    document.addEventListener("turbo:render", this.handleHide)
    document.addEventListener("turbo:submit-end", this.handleHide)
    document.addEventListener("turbo:frame-load", this.handleHide)
    document.addEventListener("turbo:fetch-request-error", this.handleHide)
    document.addEventListener("turbo:before-cache", this.handleHide)
    window.addEventListener("pageshow", this.handleHide)
    document.addEventListener("keydown", this.handleKeydown)

    this.hide()
  }

  disconnect() {
    this.clearTimers()
    document.removeEventListener("turbo:visit", this.handleVisit)
    document.removeEventListener("turbo:submit-start", this.handleSubmitStart)
    document.removeEventListener("turbo:load", this.handleHide)
    document.removeEventListener("turbo:render", this.handleHide)
    document.removeEventListener("turbo:submit-end", this.handleHide)
    document.removeEventListener("turbo:frame-load", this.handleHide)
    document.removeEventListener("turbo:fetch-request-error", this.handleHide)
    document.removeEventListener("turbo:before-cache", this.handleHide)
    window.removeEventListener("pageshow", this.handleHide)
    document.removeEventListener("keydown", this.handleKeydown)
  }

  triggerImmediate() {
    this.scheduleShow(50)
  }

  scheduleShow(debounceMs = 250) {
    this.clearTimers()
    if (this.hasPillTarget) {
      this.pillTarget.hidden = false
      this.pillTarget.setAttribute("aria-hidden", "false")
    }

    this.showTimer = window.setTimeout(() => {
      if (!this.hasOverlayTarget) return
      this.overlayTarget.hidden = false
      this.overlayTarget.setAttribute("aria-hidden", "false")
    }, debounceMs)

    this.coldStartTimer = window.setTimeout(() => {
      if (this.hasColdStartTarget) this.coldStartTarget.classList.remove("hidden")
    }, 3000)

    this.dismissTimer = window.setTimeout(() => {
      if (this.hasDismissBtnTarget) this.dismissBtnTarget.classList.remove("hidden")
    }, 5000)
  }

  hide() {
    this.clearTimers()
    if (this.hasPillTarget) {
      this.pillTarget.hidden = true
      this.pillTarget.setAttribute("aria-hidden", "true")
    }
    if (this.hasOverlayTarget) {
      this.overlayTarget.hidden = true
      this.overlayTarget.setAttribute("aria-hidden", "true")
    }
    if (this.hasColdStartTarget) this.coldStartTarget.classList.add("hidden")
    if (this.hasDismissBtnTarget) this.dismissBtnTarget.classList.add("hidden")
  }

  clearTimers() {
    if (this.showTimer) window.clearTimeout(this.showTimer)
    if (this.coldStartTimer) window.clearTimeout(this.coldStartTimer)
    if (this.dismissTimer) window.clearTimeout(this.dismissTimer)
    this.showTimer = null
    this.coldStartTimer = null
    this.dismissTimer = null
  }
}
