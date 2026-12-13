import { Controller } from "@hotwired/stimulus"

const SYNC_QUEUE_KEY = "recipe_atelier_sync_queue"
const INSTALLED_KEY = "recipe_atelier_pwa_installed"
const OFFLINE_CACHE = "recipe-atelier-offline-v4"

export default class extends Controller {
  static targets = ["installBtn", "offlineBanner", "pendingBadge", "syncToast", "iosToast", "wakingBanner", "offlineBtn"]

  connect() {
    this.relatedAppsInstalled = false
    this.wakingPollTimer = null

    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/service-worker.js").catch(() => {})
      this.onSwMessage = (event) => {
        if (event.data?.type === "SW_RENDER_WAKING") {
          this.handleRenderWaking()
        }
      }
      navigator.serviceWorker.addEventListener("message", this.onSwMessage)
    }

    this.displayModeQueries = [
      "(display-mode: standalone)",
      "(display-mode: minimal-ui)",
      "(display-mode: fullscreen)",
      "(display-mode: window-controls-overlay)"
    ].map((q) => window.matchMedia(q))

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
    this.displayModeQueries.forEach((mq) => {
      if (mq.addEventListener) mq.addEventListener("change", this.onInstallChange)
    })
    window.addEventListener("online", this.onOnline)
    window.addEventListener("offline", this.onOffline)
    document.addEventListener("turbo:load", this.onTurboLoad)

    this.checkInstalledRelatedApps()
    this.syncConnectionState()
    this.syncInstallVisibility()
    if (navigator.onLine) this.replaySyncQueue()
  }

  disconnect() {
    if ("serviceWorker" in navigator && this.onSwMessage) {
      navigator.serviceWorker.removeEventListener("message", this.onSwMessage)
    }
    if (this.wakingPollTimer) window.clearTimeout(this.wakingPollTimer)
    window.removeEventListener("pwa:installable", this.onInstallChange)
    window.removeEventListener("pwa:installed", this.onInstallChange)
    this.displayModeQueries?.forEach((mq) => {
      if (mq.removeEventListener) mq.removeEventListener("change", this.onInstallChange)
    })
    window.removeEventListener("online", this.onOnline)
    window.removeEventListener("offline", this.onOffline)
    document.removeEventListener("turbo:load", this.onTurboLoad)
  }

  async checkInstalledRelatedApps() {
    if (typeof navigator.getInstalledRelatedApps !== "function") return
    try {
      const apps = await navigator.getInstalledRelatedApps()
      if (Array.isArray(apps) && apps.length > 0) {
        this.relatedAppsInstalled = true
        this.syncInstallVisibility()
      }
    } catch (_) {}
  }

  isStandaloneOrInstalled() {
    const inAppMode =
      window.matchMedia("(display-mode: standalone)").matches ||
      window.matchMedia("(display-mode: minimal-ui)").matches ||
      window.matchMedia("(display-mode: fullscreen)").matches ||
      window.matchMedia("(display-mode: window-controls-overlay)").matches ||
      window.navigator.standalone === true ||
      (document.referrer || "").startsWith("android-app://")

    let flag = false
    try {
      flag = localStorage.getItem(INSTALLED_KEY) === "1"
    } catch (_) {}

    return inAppMode || flag || this.relatedAppsInstalled
  }

  isIosSafari() {
    const ua = window.navigator.userAgent || ""
    return /iphone|ipad|ipod/i.test(ua) && /safari/i.test(ua) && !/crios|fxios|edgios/i.test(ua)
  }

  hideInstallButton(btn) {
    btn.style.display = "none"
    btn.hidden = true
    btn.classList.add("hidden")
  }

  showInstallButton(btn) {
    btn.style.display = ""
    btn.hidden = false
    btn.classList.remove("hidden")
  }

  syncInstallVisibility() {
    if (this.isStandaloneOrInstalled()) {
      this.installBtnTargets.forEach((btn) => this.hideInstallButton(btn))
      return
    }
    const canInstall = Boolean(window.__pwaDeferredPrompt) || this.isIosSafari()
    this.installBtnTargets.forEach((btn) => {
      if (canInstall) {
        this.showInstallButton(btn)
      } else {
        this.hideInstallButton(btn)
      }
    })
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

  handleRenderWaking() {
    if (this.wakingPollTimer) return
    if (this.hasWakingBannerTarget) {
      this.wakingBannerTarget.style.display = ""
      this.wakingBannerTarget.hidden = false
      this.wakingBannerTarget.classList.remove("hidden")
    }

    let attempts = 0
    const poll = async () => {
      attempts += 1
      try {
        const res = await fetch("/health", { cache: "no-store" })
        if (res.ok) {
          const data = await res.json()
          if (data?.status === "ok") {
            this.wakingPollTimer = null
            window.location.reload()
            return
          }
        }
      } catch (_) {}

      if (attempts < 30) {
        this.wakingPollTimer = window.setTimeout(poll, 2000)
      } else {
        this.wakingPollTimer = null
        if (this.hasWakingBannerTarget) {
          this.wakingBannerTarget.style.display = "none"
          this.wakingBannerTarget.hidden = true
          this.wakingBannerTarget.classList.add("hidden")
        }
      }
    }

    this.wakingPollTimer = window.setTimeout(poll, 2000)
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
