import { Controller } from "@hotwired/stimulus"

const SYNC_QUEUE_KEY = "recipe_atelier_sync_queue"
const INSTALLED_KEY = "recipe_atelier_pwa_installed"
const OFFLINE_CACHE = "recipe-atelier-offline-v2"

export default class extends Controller {
  static targets = ["installBtn", "offlineBanner", "pendingBadge", "syncToast", "iosToast", "offlineBtn"]

  connect() {
    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/service-worker.js").catch(() => {})
    }

    this.standaloneQuery = window.matchMedia("(display-mode: standalone)")
    this.onInstallChange = () => this.syncInstallVisibility()
    this.onOnline = () => {
      this.syncConnectionState()
      this.replaySyncQueue()
    }
    this.onOffline = () => this.syncConnectionState()
    this.onTurboLoad = () => {
      this.syncConnectionState()
      this.syncInstallVisibility()
    }

    window.addEventListener("pwa:installable", this.onInstallChange)
    window.addEventListener("pwa:installed", this.onInstallChange)
    if (this.standaloneQuery.addEventListener) {
      this.standaloneQuery.addEventListener("change", this.onInstallChange)
    }
    window.addEventListener("online", this.onOnline)
    window.addEventListener("offline", this.onOffline)
    document.addEventListener("turbo:load", this.onTurboLoad)

    this.syncConnectionState()
    this.syncInstallVisibility()
    if (navigator.onLine) this.replaySyncQueue()
  }

  disconnect() {
    window.removeEventListener("pwa:installable", this.onInstallChange)
    window.removeEventListener("pwa:installed", this.onInstallChange)
    if (this.standaloneQuery?.removeEventListener) {
      this.standaloneQuery.removeEventListener("change", this.onInstallChange)
    }
    window.removeEventListener("online", this.onOnline)
    window.removeEventListener("offline", this.onOffline)
    document.removeEventListener("turbo:load", this.onTurboLoad)
  }

  isStandaloneOrInstalled() {
    const standalone =
      window.matchMedia("(display-mode: standalone)").matches ||
      window.matchMedia("(display-mode: window-controls-overlay)").matches ||
      window.navigator.standalone === true
    let flag = false
    try {
      flag = localStorage.getItem(INSTALLED_KEY) === "1"
    } catch (_) {}
    return standalone || flag
  }

  isIosSafari() {
    const ua = window.navigator.userAgent || ""
    return /iphone|ipad|ipod/i.test(ua) && /safari/i.test(ua) && !/crios|fxios|edgios/i.test(ua)
  }

  syncInstallVisibility() {
    if (this.isStandaloneOrInstalled()) {
      this.installBtnTargets.forEach((btn) => btn.classList.add("hidden"))
      return
    }
    const canInstall = Boolean(window.__pwaDeferredPrompt) || this.isIosSafari()
    this.installBtnTargets.forEach((btn) => btn.classList.toggle("hidden", !canInstall))
  }

  async install(event) {
    event.preventDefault()
    if (this.isStandaloneOrInstalled()) {
      this.syncInstallVisibility()
      return
    }

    const promptEvent = window.__pwaDeferredPrompt
    if (!promptEvent) {
      if (this.isIosSafari() && this.hasIosToastTarget) {
        this.iosToastTarget.classList.remove("hidden")
        window.setTimeout(() => this.iosToastTarget.classList.add("hidden"), 5000)
      }
      return
    }

    promptEvent.prompt()
    const { outcome } = await promptEvent.userChoice
    window.__pwaDeferredPrompt = null

    if (outcome === "accepted") {
      try { localStorage.setItem(INSTALLED_KEY, "1") } catch (_) {}
    }
    this.syncInstallVisibility()
  }

  async saveOffline(event) {
    const btn = event.currentTarget
    if (!("caches" in window)) return

    const urls = JSON.parse(btn.dataset.urls || "[]")
    const images = JSON.parse(btn.dataset.images || "[]")
    const targets = [window.location.pathname, ...urls, ...images].filter((u) => u && !u.startsWith("data:"))

    btn.disabled = true
    try {
      const cache = await caches.open(OFFLINE_CACHE)
      await Promise.allSettled(targets.map((url) => cache.add(url)))
      btn.textContent = `✓ ${btn.dataset.savedLabel || "Saved for offline use"}`
    } finally {
      btn.disabled = false
    }
  }

  handlePantrySubmit(event) {
    if (navigator.onLine) return

    event.preventDefault()
    const form = event.currentTarget
    const qtyInput = form.querySelector("input[name='food[quantity]']")
    if (!qtyInput) return

    const quantity = parseInt(qtyInput.value || "0", 10)
    const queue = this.readQueue()
    const url = form.action
    const existing = queue.find((item) => item.url === url)
    if (existing) {
      existing.quantity = quantity
    } else {
      queue.push({ url, quantity })
    }
    this.writeQueue(queue)
    this.updatePendingBadge()

    const row = form.closest("tr")
    const dot = row?.querySelector("[data-stock-dot]")
    if (dot) {
      dot.classList.toggle("bg-[#65A30D]", quantity > 0)
      dot.classList.toggle("bg-[#EA580C]", quantity <= 0)
    }
  }

  async replaySyncQueue() {
    const queue = this.readQueue()
    if (queue.length === 0) return

    const csrf = document.querySelector("meta[name='csrf-token']")?.content || ""
    const remaining = []

    for (const item of queue) {
      try {
        const body = new URLSearchParams({ "food[quantity]": String(item.quantity) })
        const res = await fetch(item.url, {
          method: "PATCH",
          headers: {
            "X-CSRF-Token": csrf,
            "Content-Type": "application/x-www-form-urlencoded",
            Accept: "text/vnd.turbo-stream.html, text/html"
          },
          body: body.toString(),
          credentials: "same-origin"
        })
        if (!res.ok) remaining.push(item)
      } catch (_) {
        remaining.push(item)
      }
    }

    this.writeQueue(remaining)
    this.updatePendingBadge()
    if (remaining.length === 0 && this.hasSyncToastTarget) {
      this.syncToastTarget.classList.remove("hidden")
      window.setTimeout(() => this.syncToastTarget.classList.add("hidden"), 3000)
    }
  }

  syncConnectionState() {
    const offline = !navigator.onLine
    if (this.hasOfflineBannerTarget) {
      this.offlineBannerTarget.classList.toggle("hidden", !offline)
    }
    document.querySelectorAll("[data-ai-requires-online]").forEach((el) => {
      el.disabled = offline
      el.classList.toggle("opacity-50", offline)
      el.classList.toggle("cursor-not-allowed", offline)
    })
    document.querySelectorAll("[data-ai-offline-note]").forEach((el) => {
      el.classList.toggle("hidden", !offline)
    })
    this.updatePendingBadge()
  }

  updatePendingBadge() {
    if (!this.hasPendingBadgeTarget) return
    const count = this.readQueue().length
    this.pendingBadgeTarget.classList.toggle("hidden", count === 0)
    const tpl = this.pendingBadgeTarget.dataset.template || "Pending sync (%{count})"
    this.pendingBadgeTarget.textContent = tpl.replace("%{count}", count)
  }

  readQueue() {
    try {
      const parsed = JSON.parse(localStorage.getItem(SYNC_QUEUE_KEY) || "[]")
      return Array.isArray(parsed) ? parsed : []
    } catch (_) {
      return []
    }
  }

  writeQueue(queue) {
    try {
      localStorage.setItem(SYNC_QUEUE_KEY, JSON.stringify(queue))
    } catch (_) {}
  }
}
