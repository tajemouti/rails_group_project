import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["slide", "caption", "dot"]
  static values = { interval: { type: Number, default: 5500 } }

  connect() {
    this.index = 0
    this.timer = null
    this.touchStartX = null
    this.reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    this.render()
    if (!this.reducedMotion && this.slideTargets.length > 1) {
      this.startAutoplay()
    }
  }

  disconnect() {
    this.stopAutoplay()
  }

  startAutoplay() {
    this.stopAutoplay()
    if (this.reducedMotion || this.slideTargets.length <= 1) return
    this.timer = window.setInterval(() => this.next(), this.intervalValue)
  }

  stopAutoplay() {
    if (this.timer) {
      window.clearInterval(this.timer)
      this.timer = null
    }
  }

  pause() {
    this.stopAutoplay()
  }

  resume() {
    this.startAutoplay()
  }

  next() {
    if (this.slideTargets.length <= 1) return
    this.index = (this.index + 1) % this.slideTargets.length
    this.render()
  }

  prev() {
    if (this.slideTargets.length <= 1) return
    this.index = (this.index - 1 + this.slideTargets.length) % this.slideTargets.length
    this.render()
  }

  goTo(event) {
    const idx = parseInt(event.currentTarget.dataset.index || "0", 10)
    if (Number.isNaN(idx)) return
    this.index = idx % this.slideTargets.length
    this.render()
    this.startAutoplay()
  }

  onKeydown(event) {
    const isRtl = document.documentElement.dir === "rtl"
    if (event.key === "ArrowRight") {
      event.preventDefault()
      isRtl ? this.prev() : this.next()
    } else if (event.key === "ArrowLeft") {
      event.preventDefault()
      isRtl ? this.next() : this.prev()
    }
  }

  onTouchStart(event) {
    this.touchStartX = event.changedTouches?.[0]?.clientX ?? null
  }

  onTouchEnd(event) {
    if (this.touchStartX === null) return
    const endX = event.changedTouches?.[0]?.clientX ?? this.touchStartX
    const delta = endX - this.touchStartX
    this.touchStartX = null
    if (Math.abs(delta) < 40) return

    const isRtl = document.documentElement.dir === "rtl"
    if (delta < 0) {
      isRtl ? this.prev() : this.next()
    } else {
      isRtl ? this.next() : this.prev()
    }
    this.startAutoplay()
  }

  render() {
    this.slideTargets.forEach((el, i) => {
      const active = i === this.index
      el.classList.toggle("opacity-100", active)
      el.classList.toggle("z-10", active)
      el.classList.toggle("pointer-events-auto", active)
      el.classList.toggle("opacity-0", !active)
      el.classList.toggle("z-0", !active)
      el.classList.toggle("pointer-events-none", !active)
      el.setAttribute("aria-hidden", String(!active))
    })

    this.captionTargets.forEach((el, i) => {
      const active = i === this.index
      el.classList.toggle("hidden", !active)
      el.setAttribute("aria-hidden", String(!active))
    })

    this.dotTargets.forEach((dot, i) => {
      const active = i === this.index
      dot.classList.toggle("w-5", active)
      dot.classList.toggle("bg-[#C2410C]", active)
      dot.classList.toggle("dark:bg-[#FB923C]", active)
      dot.classList.toggle("w-1.5", !active)
      dot.classList.toggle("bg-[#5C4F46]/30", !active)
      dot.classList.toggle("dark:bg-[#C4B7AA]/30", !active)
      dot.setAttribute("aria-current", active ? "true" : "false")
    })
  }
}
