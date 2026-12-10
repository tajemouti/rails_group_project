import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["sunIcon", "moonIcon"]

  connect() {
    this.syncIcons()
  }

  toggle() {
    const html = document.documentElement
    const isDark = html.classList.toggle("dark")
    try {
      localStorage.setItem("recipe-atelier-theme", isDark ? "dark" : "light")
    } catch (_) {}
    this.syncIcons()
  }

  syncIcons() {
    const isDark = document.documentElement.classList.contains("dark")
    if (this.hasSunIconTarget) this.sunIconTarget.classList.toggle("hidden", !isDark)
    if (this.hasMoonIconTarget) this.moonIconTarget.classList.toggle("hidden", isDark)
  }
}
