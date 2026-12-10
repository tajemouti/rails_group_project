import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["installBtn"]

  connect() {
    this.deferredPrompt = null

    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/sw.js").catch(() => {})
    }

    this.onBeforeInstall = (event) => {
      event.preventDefault()
      this.deferredPrompt = event
      if (this.hasInstallBtnTarget) {
        this.installBtnTarget.classList.remove("hidden")
      }
    }

    this.onInstalled = () => {
      this.deferredPrompt = null
      if (this.hasInstallBtnTarget) {
        const installedLabel = this.installBtnTarget.dataset.installedLabel
        if (installedLabel) this.installBtnTarget.textContent = installedLabel
        this.installBtnTarget.disabled = true
      }
    }

    window.addEventListener("beforeinstallprompt", this.onBeforeInstall)
    window.addEventListener("appinstalled", this.onInstalled)
  }

  disconnect() {
    window.removeEventListener("beforeinstallprompt", this.onBeforeInstall)
    window.removeEventListener("appinstalled", this.onInstalled)
  }

  async install() {
    if (!this.deferredPrompt) return
    this.deferredPrompt.prompt()
    await this.deferredPrompt.userChoice
    this.deferredPrompt = null
  }
}
