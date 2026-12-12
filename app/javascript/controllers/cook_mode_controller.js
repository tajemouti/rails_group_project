import { Controller } from "@hotwired/stimulus"

const DURATION_REGEX = /(\d+)\s*(hours?|hrs?|heures?|ساعات|ساعة|minutes?|mins?|min|دقائق|دقيقة|د)(?=\s|$|[.,،؛!؟)])/gi

function parseStepDurations(text) {
  const results = []
  let match
  DURATION_REGEX.lastIndex = 0
  while ((match = DURATION_REGEX.exec(text)) !== null) {
    const num = parseInt(match[1], 10)
    if (!num || num <= 0) continue
    const unit = match[2].toLowerCase()
    const isHour = unit.startsWith("h") || unit.includes("ساع")
    const seconds = isHour ? num * 3600 : num * 60
    if (!results.some((r) => r.seconds === seconds)) {
      results.push({ seconds, label: formatTime(seconds) })
    }
  }
  return results
}

function formatTime(totalSeconds) {
  const clamped = Math.max(0, totalSeconds)
  const hrs = Math.floor(clamped / 3600)
  const mins = Math.floor((clamped % 3600) / 60)
  const secs = clamped % 60
  const pad = (n) => String(n).padStart(2, "0")
  return hrs > 0 ? `${hrs}:${pad(mins)}:${pad(secs)}` : `${pad(mins)}:${pad(secs)}`
}

function playChime() {
  try {
    const AudioCtx = window.AudioContext || window.webkitAudioContext
    if (!AudioCtx) return
    const ctx = new AudioCtx()
    ;[523.25, 659.25, 783.99].forEach((freq, idx) => {
      const osc = ctx.createOscillator()
      const gain = ctx.createGain()
      osc.type = "sine"
      osc.frequency.value = freq
      gain.gain.setValueAtTime(0.001, ctx.currentTime + idx * 0.16)
      gain.gain.exponentialRampToValueAtTime(0.18, ctx.currentTime + idx * 0.16 + 0.03)
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + idx * 0.16 + 0.55)
      osc.connect(gain)
      gain.connect(ctx.destination)
      osc.start(ctx.currentTime + idx * 0.16)
      osc.stop(ctx.currentTime + idx * 0.16 + 0.6)
    })
  } catch (_) {}
}

export default class extends Controller {
  static values = {
    steps: { type: Array, default: [] },
    stepTemplate: { type: String, default: "Step %{current} of %{total}" },
    startTimerLabel: { type: String, default: "Start" }
  }

  static targets = [
    "overlay", "stepText", "stepCounter", "progressBar",
    "prevBtn", "nextBtn", "finishBar", "timerChips",
    "timersBar", "wakeBadge", "ingredientsDrawer"
  ]

  connect() {
    this.isOpen = false
    this.currentIndex = 0
    this.wakeLock = null
    this.timers = []
    this.timerCounter = 0

    this.onKeydown = (event) => this.handleKeydown(event)
    this.onVisibility = () => {
      if (this.isOpen && document.visibilityState === "visible") this.requestWakeLock()
    }

    document.addEventListener("keydown", this.onKeydown)
    document.addEventListener("visibilitychange", this.onVisibility)
    this.tickInterval = window.setInterval(() => this.tickTimers(), 1000)
  }

  disconnect() {
    this.close()
    document.removeEventListener("keydown", this.onKeydown)
    document.removeEventListener("visibilitychange", this.onVisibility)
    if (this.tickInterval) window.clearInterval(this.tickInterval)
  }

  open() {
    if (!this.hasOverlayTarget) return
    this.isOpen = true
    this.currentIndex = 0
    document.body.classList.add("overflow-hidden")
    this.overlayTarget.hidden = false
    this.overlayTarget.setAttribute("aria-hidden", "false")
    this.renderStep()
    this.requestWakeLock()
  }

  close() {
    this.isOpen = false
    document.body.classList.remove("overflow-hidden")
    if (this.hasOverlayTarget) {
      this.overlayTarget.hidden = true
      this.overlayTarget.setAttribute("aria-hidden", "true")
    }
    if (this.hasIngredientsDrawerTarget) {
      this.ingredientsDrawerTarget.classList.add("hidden")
    }
    this.releaseWakeLock()
  }

  next() {
    if (this.currentIndex < this.stepsValue.length - 1) {
      this.currentIndex += 1
      this.renderStep()
    }
  }

  prev() {
    if (this.currentIndex > 0) {
      this.currentIndex -= 1
      this.renderStep()
    }
  }

  toggleIngredients() {
    if (this.hasIngredientsDrawerTarget) {
      this.ingredientsDrawerTarget.classList.toggle("hidden")
    }
  }

  handleKeydown(event) {
    if (!this.isOpen) return
    const isRtl = document.documentElement.dir === "rtl"
    if (event.key === "Escape") this.close()
    if (event.key === "ArrowRight") isRtl ? this.prev() : this.next()
    if (event.key === "ArrowLeft") isRtl ? this.next() : this.prev()
  }

  renderStep() {
    const steps = this.stepsValue
    const total = Math.max(steps.length, 1)
    const text = steps[this.currentIndex] || ""

    if (this.hasStepTextTarget) this.stepTextTarget.textContent = text
    if (this.hasStepCounterTarget) {
      this.stepCounterTarget.textContent = this.stepTemplateValue
        .replace("%{current}", this.currentIndex + 1)
        .replace("%{total}", total)
    }
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${Math.round(((this.currentIndex + 1) / total) * 100)}%`
    }
    if (this.hasPrevBtnTarget) this.prevBtnTarget.disabled = this.currentIndex === 0
    if (this.hasNextBtnTarget) this.nextBtnTarget.disabled = this.currentIndex >= total - 1
    if (this.hasFinishBarTarget) {
      this.finishBarTarget.classList.toggle("hidden", this.currentIndex < total - 1)
    }

    this.renderTimerChips(text)
  }

  renderTimerChips(text) {
    if (!this.hasTimerChipsTarget) return
    const durations = parseStepDurations(text)
    if (durations.length === 0) {
      this.timerChipsTarget.innerHTML = ""
      return
    }
    this.timerChipsTarget.innerHTML = durations
      .map(
        (d) => `<button type="button" data-action="click->cook-mode#startTimer" data-seconds="${d.seconds}"
          class="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-mono font-semibold bg-[#C2410C]/15 text-[#C2410C] dark:bg-[#FB923C]/20 dark:text-[#FB923C] hover:bg-[#C2410C] hover:text-white cursor-pointer transition-colors">
          <span>⏱</span><span>${this.startTimerLabelValue} ${d.label}</span>
        </button>`
      )
      .join("")
  }

  startTimer(event) {
    const seconds = parseInt(event.currentTarget.dataset.seconds || "0", 10)
    if (seconds <= 0) return
    this.timerCounter += 1
    this.timers.push({ id: this.timerCounter, total: seconds, remaining: seconds, running: true, done: false })
    this.renderTimersBar()
  }

  toggleTimer(event) {
    const id = parseInt(event.currentTarget.dataset.timerId, 10)
    const timer = this.timers.find((t) => t.id === id)
    if (!timer || timer.done) return
    timer.running = !timer.running
    this.renderTimersBar()
  }

  resetTimer(event) {
    const id = parseInt(event.currentTarget.dataset.timerId, 10)
    const timer = this.timers.find((t) => t.id === id)
    if (!timer) return
    timer.remaining = timer.total
    timer.running = false
    timer.done = false
    this.renderTimersBar()
  }

  removeTimer(event) {
    const id = parseInt(event.currentTarget.dataset.timerId, 10)
    this.timers = this.timers.filter((t) => t.id !== id)
    this.renderTimersBar()
  }

  tickTimers() {
    let changed = false
    this.timers.forEach((timer) => {
      if (!timer.running || timer.done) return
      timer.remaining -= 1
      changed = true
      if (timer.remaining <= 0) {
        timer.remaining = 0
        timer.running = false
        timer.done = true
        playChime()
      }
    })
    if (changed) this.renderTimersBar()
  }

  renderTimersBar() {
    if (!this.hasTimersBarTarget) return
    if (this.timers.length === 0) {
      this.timersBarTarget.innerHTML = ""
      this.timersBarTarget.classList.add("hidden")
      return
    }
    this.timersBarTarget.classList.remove("hidden")
    this.timersBarTarget.innerHTML = this.timers
      .map((t) => {
        const pulse = t.done ? "animate-pulse border-[#4D7C0F] bg-[#4D7C0F]/15 text-[#4D7C0F] dark:text-[#84CC16]" : "border-[#E8DFD1] dark:border-[#362C26] bg-[#FFFDF9] dark:bg-[#221C18]"
        return `<div class="inline-flex items-center gap-2 rounded-full border px-3.5 py-1.5 text-xs font-mono shadow-sm ${pulse}">
          <span class="font-bold tabular-nums">${formatTime(t.remaining)}</span>
          <button type="button" data-action="click->cook-mode#toggleTimer" data-timer-id="${t.id}" class="px-1.5 cursor-pointer hover:text-[#C2410C]">${t.running ? "⏸" : "▶"}</button>
          <button type="button" data-action="click->cook-mode#resetTimer" data-timer-id="${t.id}" class="px-1 cursor-pointer hover:text-[#C2410C]">↺</button>
          <button type="button" data-action="click->cook-mode#removeTimer" data-timer-id="${t.id}" class="px-1 cursor-pointer hover:text-[#C2410C]">×</button>
        </div>`
      })
      .join("")
  }

  async requestWakeLock() {
    if (!("wakeLock" in navigator)) return
    try {
      this.wakeLock = await navigator.wakeLock.request("screen")
      if (this.hasWakeBadgeTarget) this.wakeBadgeTarget.classList.remove("hidden")
    } catch (_) {}
  }

  releaseWakeLock() {
    if (this.wakeLock) {
      this.wakeLock.release().catch(() => {})
      this.wakeLock = null
    }
    if (this.hasWakeBadgeTarget) this.wakeBadgeTarget.classList.add("hidden")
  }
}
