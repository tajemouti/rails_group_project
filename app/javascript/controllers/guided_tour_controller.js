import { Controller } from "@hotwired/stimulus"

const TOUR_SEEN_KEY = "ra_tour_seen"

export default class extends Controller {
  static targets = [
    "welcomePill", "overlay", "spotlight", "card",
    "stepCounter", "title", "body", "illustration",
    "prevBtn", "nextBtn", "finishBtn", "dots"
  ]
  static values = { steps: Array }

  connect() {
    this.index = 0
    this.active = false
    this.onKeydown = (e) => this.handleKeydown(e)
    this.onResize = () => { if (this.active) this.positionSpotlight() }

    this.maybeShowWelcomePill()
  }

  disconnect() {
    this.unbindGlobalListeners()
  }

  maybeShowWelcomePill() {
    if (!this.hasWelcomePillTarget) return
    let seen = false
    try { seen = localStorage.getItem(TOUR_SEEN_KEY) === "1" } catch (_) {}
    if (!seen) {
      this.welcomePillTarget.style.display = ""
      this.welcomePillTarget.hidden = false
      this.welcomePillTarget.classList.remove("hidden")
    }
  }

  dismissPill() {
    this.markSeen()
    if (this.hasWelcomePillTarget) {
      this.welcomePillTarget.style.display = "none"
      this.welcomePillTarget.hidden = true
      this.welcomePillTarget.classList.add("hidden")
    }
  }

  start(event) {
    if (event) event.preventDefault()
    this.dismissPill()
    this.index = 0
    this.active = true

    if (this.hasOverlayTarget) {
      this.overlayTarget.style.display = ""
      this.overlayTarget.hidden = false
      this.overlayTarget.classList.remove("hidden")
    }
    this.bindGlobalListeners()
    this.renderStep()
  }

  close() {
    this.active = false
    this.markSeen()
    this.unbindGlobalListeners()
    if (this.hasOverlayTarget) {
      this.overlayTarget.style.display = "none"
      this.overlayTarget.hidden = true
      this.overlayTarget.classList.add("hidden")
    }
    if (this.hasSpotlightTarget) {
      this.spotlightTarget.style.display = "none"
    }
  }

  next() {
    if (this.index < this.stepsValue.length - 1) {
      this.index += 1
      this.renderStep()
    } else {
      this.close()
    }
  }

  prev() {
    if (this.index > 0) {
      this.index -= 1
      this.renderStep()
    }
  }

  handleKeydown(event) {
    if (!this.active) return
    const isRtl = document.documentElement.dir === "rtl"
    if (event.key === "Escape") {
      this.close()
    } else if (event.key === "ArrowRight") {
      isRtl ? this.prev() : this.next()
    } else if (event.key === "ArrowLeft") {
      isRtl ? this.next() : this.prev()
    }
  }

  bindGlobalListeners() {
    document.addEventListener("keydown", this.onKeydown)
    window.addEventListener("resize", this.onResize)
    window.addEventListener("scroll", this.onResize, { passive: true })
  }

  unbindGlobalListeners() {
    document.removeEventListener("keydown", this.onKeydown)
    window.removeEventListener("resize", this.onResize)
    window.removeEventListener("scroll", this.onResize)
  }

  renderStep() {
    const step = this.stepsValue[this.index]
    if (!step) return

    const total = this.stepsValue.length
    if (this.hasStepCounterTarget) this.stepCounterTarget.textContent = `${this.index + 1} / ${total}`
    if (this.hasTitleTarget) this.titleTarget.textContent = step.title
    if (this.hasBodyTarget) this.bodyTarget.textContent = step.body
    if (this.hasIllustrationTarget) this.illustrationTarget.innerHTML = this.svgFor(step.icon)

    if (this.hasPrevBtnTarget) this.prevBtnTarget.classList.toggle("hidden", this.index === 0)
    if (this.hasNextBtnTarget) this.nextBtnTarget.classList.toggle("hidden", this.index === total - 1)
    if (this.hasFinishBtnTarget) this.finishBtnTarget.classList.toggle("hidden", this.index !== total - 1)

    if (this.hasDotsTarget) {
      this.dotsTarget.innerHTML = this.stepsValue.map((_, i) => (
        `<span class="h-1.5 rounded-full transition-all ${i === this.index ? "w-5 bg-[#C2410C] dark:bg-[#FB923C]" : "w-1.5 bg-[#E8DFD1] dark:bg-[#362C26]"}"></span>`
      )).join("")
    }

    this.positionSpotlight(step.selector)
  }

  positionSpotlight(selector) {
    if (!this.hasSpotlightTarget) return
    const targetEl = selector ? document.querySelector(selector) : null
    if (!targetEl) {
      this.spotlightTarget.style.display = "none"
      return
    }

    targetEl.scrollIntoView({ behavior: "smooth", block: "center" })
    window.setTimeout(() => {
      if (!this.active) return
      const rect = targetEl.getBoundingClientRect()
      if (rect.width === 0 || rect.height === 0) {
        this.spotlightTarget.style.display = "none"
        return
      }
      const pad = 8
      this.spotlightTarget.style.display = "block"
      this.spotlightTarget.style.top = `${Math.max(4, rect.top - pad)}px`
      this.spotlightTarget.style.left = `${Math.max(4, rect.left - pad)}px`
      this.spotlightTarget.style.width = `${Math.min(window.innerWidth - 8, rect.width + pad * 2)}px`
      this.spotlightTarget.style.height = `${Math.min(window.innerHeight - 8, rect.height + pad * 2)}px`
    }, 220)
  }

  svgFor(icon) {
    const icons = {
      discover: `<svg class="w-10 h-10 text-[#C2410C] dark:text-[#FB923C]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><circle cx="12" cy="12" r="9"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3"/><circle cx="12" cy="12" r="3"/></svg>`,
      ai: `<svg class="w-10 h-10 text-[#C2410C] dark:text-[#FB923C]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><path d="M12 3l2.2 4.8L19 10l-4.8 2.2L12 17l-2.2-4.8L5 10l4.8-2.2L12 3z"/><path d="M19 16l1 2 2 1-2 1-1 2-1-2-2-1 2-1 1-2z"/></svg>`,
      pantry: `<svg class="w-10 h-10 text-[#4D7C0F] dark:text-[#84CC16]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="m3.3 7 8.7 5 8.7-5M12 22V12"/></svg>`,
      cook: `<svg class="w-10 h-10 text-[#C2410C] dark:text-[#FB923C]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2.5M9 2h6"/></svg>`,
      planner: `<svg class="w-10 h-10 text-[#4D7C0F] dark:text-[#84CC16]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/><path d="m9 16 2 2 4-4"/></svg>`
    }
    return icons[icon] || icons.discover
  }

  markSeen() {
    try { localStorage.setItem(TOUR_SEEN_KEY, "1") } catch (_) {}
  }
}
