import { Controller } from "@hotwired/stimulus"

const COOKIE_NAME = "ra_viewport"

export default class extends Controller {
  static values = {
    current: { type: String, default: "desktop" }
  }

  connect() {
    this.resizeTimer = null
    this.syncViewport(true)
    this.onResize = () => {
      if (this.resizeTimer) window.clearTimeout(this.resizeTimer)
      this.resizeTimer = window.setTimeout(() => this.syncViewport(true), 260)
    }
    window.addEventListener("resize", this.onResize, { passive: true })
  }

  disconnect() {
    if (this.resizeTimer) window.clearTimeout(this.resizeTimer)
    window.removeEventListener("resize", this.onResize)
  }

  syncViewport(allowReload) {
    const detected = window.innerWidth < 768 ? "mobile" : "desktop"
    document.cookie = `${COOKIE_NAME}=${detected}; path=/; max-age=31536000; SameSite=Lax`

    if (!allowReload || detected === this.currentValue) return
    if (window.location.search.includes("per_page=")) return

    if (window.Turbo?.visit) {
      window.Turbo.visit(window.location.href, { action: "replace" })
    } else {
      window.location.reload()
    }
  }
}
