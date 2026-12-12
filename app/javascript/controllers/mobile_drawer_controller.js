import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["backdrop", "panel", "toggleBtn"]

  connect() {
    this.isOpen = false
    this.handleKeydown = (event) => {
      if (event.key === "Escape" && this.isOpen) this.close()
    }
    this.handleBeforeVisit = () => this.close()

    document.addEventListener("keydown", this.handleKeydown)
    document.addEventListener("turbo:before-visit", this.handleBeforeVisit)
  }

  disconnect() {
    this.unlockScroll()
    document.removeEventListener("keydown", this.handleKeydown)
    document.removeEventListener("turbo:before-visit", this.handleBeforeVisit)
  }

  open() {
    if (this.isOpen) return
    this.isOpen = true
    this.lockScroll()

    if (this.hasBackdropTarget) {
      this.backdropTarget.hidden = false
      requestAnimationFrame(() => {
        this.backdropTarget.classList.remove("opacity-0")
        this.backdropTarget.classList.add("opacity-100")
      })
    }

    if (this.hasPanelTarget) {
      this.panelTarget.hidden = false
      this.panelTarget.setAttribute("aria-hidden", "false")
      requestAnimationFrame(() => {
        this.panelTarget.classList.remove("translate-x-full", "rtl:-translate-x-full")
        this.panelTarget.classList.add("translate-x-0")
      })
    }

    if (this.hasToggleBtnTarget) {
      this.toggleBtnTarget.setAttribute("aria-expanded", "true")
    }
  }

  close() {
    if (!this.isOpen) return
    this.isOpen = false
    this.unlockScroll()

    if (this.hasBackdropTarget) {
      this.backdropTarget.classList.remove("opacity-100")
      this.backdropTarget.classList.add("opacity-0")
      window.setTimeout(() => {
        if (!this.isOpen && this.hasBackdropTarget) this.backdropTarget.hidden = true
      }, 280)
    }

    if (this.hasPanelTarget) {
      this.panelTarget.classList.remove("translate-x-0")
      this.panelTarget.classList.add("translate-x-full", "rtl:-translate-x-full")
      this.panelTarget.setAttribute("aria-hidden", "true")
      window.setTimeout(() => {
        if (!this.isOpen && this.hasPanelTarget) this.panelTarget.hidden = true
      }, 280)
    }

    if (this.hasToggleBtnTarget) {
      this.toggleBtnTarget.setAttribute("aria-expanded", "false")
    }
  }

  lockScroll() {
    document.body.classList.add("overflow-hidden")
  }

  unlockScroll() {
    document.body.classList.remove("overflow-hidden")
  }
}
