import { Controller } from "@hotwired/stimulus"

const DURATION_REGEX = /(\d+)\s*(hours?|hrs?|heures?|ساعات|ساعة|minutes?|mins?|min|دقائق|دقيقة|د)(?=\s|$|[.,،؛!؟)])/gi
const LOCALE_LANG_MAP = { en: "en-US", fr: "fr-FR", ar: "ar-SA" }
const REPEAT_MAX = 3
const REPEAT_PAUSE_SECONDS = 10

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
    startTimerLabel: { type: String, default: "Start" },
    locale: { type: String, default: "en" },
    timerDoneSpeech: { type: String, default: "Time's up! Your timer has finished." },
    readLabel: { type: String, default: "Read Step" },
    pauseReadLabel: { type: String, default: "Pause" },
    readingStatusTemplate: { type: String, default: "Reading %{count}/3" },
    repeatingStatusTemplate: { type: String, default: "Repeating in %{seconds}s…" }
  }

  static targets = [
    "overlay", "stepText", "stepCounter", "progressBar",
    "prevBtn", "nextBtn", "finishBar", "timerChips",
    "timersBar", "wakeBadge", "ingredientsDrawer",
    "readBtn", "readIcon", "readLabel", "readStatus"
  ]

  connect() {
    this.isOpen = false
    this.currentIndex = 0
    this.wakeLock = null
    this.timers = []
    this.timerCounter = 0

    // Voice narration state
    this.isReading = false
    this.readCycle = 0
    this.repeatCountdown = 0
    this.repeatTimer = null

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
    this.stopReading()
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
      this.stopReading()
      this.currentIndex += 1
      this.renderStep()
    }
  }

  prev() {
    if (this.currentIndex > 0) {
      this.stopReading()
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

  // --- 3x Trilingual Step Narration with 10s Interval ---

  toggleReadAloud() {
    if (this.isReading) {
      this.stopReading()
    } else {
      this.startReadingCycle()
    }
  }

  startReadingCycle() {
    if (!("speechSynthesis" in window)) return
    const text = this.stepsValue[this.currentIndex] || ""
    if (!text) return

    this.stopReading()
    this.isReading = true
    this.readCycle = 1
    this.updateReadUI(this.readingStatusTemplateValue.replace("%{count}", "1"))
    this.speakStep(text)
  }

  speakStep(text) {
    if (!this.isReading || !("speechSynthesis" in window)) return

    window.speechSynthesis.cancel()
    const utterance = this.buildUtterance(text)
    utterance.onend = () => {
      if (!this.isReading) return
      if (this.readCycle < REPEAT_MAX) {
        this.startRepeatCountdown(text)
      } else {
        this.stopReading()
      }
    }
    utterance.onerror = () => {
      if (this.isReading) this.stopReading()
    }
    window.speechSynthesis.speak(utterance)
  }

  startRepeatCountdown(text) {
    this.repeatCountdown = REPEAT_PAUSE_SECONDS
    this.updateReadUI(this.repeatingStatusTemplateValue.replace("%{seconds}", String(this.repeatCountdown)))

    this.repeatTimer = window.setInterval(() => {
      if (!this.isReading) {
        this.clearRepeatTimer()
        return
      }
      this.repeatCountdown -= 1
      if (this.repeatCountdown <= 0) {
        this.clearRepeatTimer()
        this.readCycle += 1
        this.updateReadUI(this.readingStatusTemplateValue.replace("%{count}", String(this.readCycle)))
        this.speakStep(text)
      } else {
        this.updateReadUI(this.repeatingStatusTemplateValue.replace("%{seconds}", String(this.repeatCountdown)))
      }
    }, 1000)
  }

  stopReading() {
    this.isReading = false
    this.readCycle = 0
    this.repeatCountdown = 0
    this.clearRepeatTimer()
    if ("speechSynthesis" in window) {
      try { window.speechSynthesis.cancel() } catch (_) {}
    }
    this.updateReadUI(null)
  }

  clearRepeatTimer() {
    if (this.repeatTimer) {
      window.clearInterval(this.repeatTimer)
      this.repeatTimer = null
    }
  }

  updateReadUI(statusText) {
    if (this.hasReadIconTarget) this.readIconTarget.textContent = this.isReading ? "⏸" : "▶"
    if (this.hasReadLabelTarget) {
      this.readLabelTarget.textContent = this.isReading ? this.pauseReadLabelValue : this.readLabelValue
    }
    if (this.hasReadStatusTarget) {
      if (statusText) {
        this.readStatusTarget.textContent = statusText
        this.readStatusTarget.classList.remove("hidden")
      } else {
        this.readStatusTarget.textContent = ""
        this.readStatusTarget.classList.add("hidden")
      }
    }
  }

  buildUtterance(text) {
    const langTag = LOCALE_LANG_MAP[this.localeValue] || "en-US"
    const utterance = new SpeechSynthesisUtterance(text)
    utterance.lang = langTag
    utterance.rate = 0.96
    const voices = window.speechSynthesis.getVoices() || []
    const exact = voices.find((v) => v.lang?.toLowerCase() === langTag.toLowerCase())
    const prefix = voices.find((v) => v.lang?.toLowerCase().startsWith(this.localeValue.toLowerCase()))
    if (exact || prefix) utterance.voice = exact || prefix
    return utterance
  }

  speakTimerAlert() {
    if (!("speechSynthesis" in window)) return
    try {
      const utterance = this.buildUtterance(this.timerDoneSpeechValue)
      window.speechSynthesis.speak(utterance)
    } catch (_) {}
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
        this.speakTimerAlert()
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
    const radius = 24
    const circumference = 2 * Math.PI * radius

    this.timersBarTarget.innerHTML = this.timers
      .map((t) => {
        const progress = t.total > 0 ? t.remaining / t.total : 0
        const dashOffset = (circumference * (1 - progress)).toFixed(1)
        const urgent = !t.done && t.remaining <= 10
        const cardTone = t.done
          ? "animate-pulse border-[#4D7C0F] ring-2 ring-[#4D7C0F]/40 bg-[#4D7C0F]/12 text-[#365314] dark:text-[#BEF264]"
          : urgent
            ? "animate-pulse border-[#EA580C] ring-2 ring-[#EA580C]/45 bg-[#FFFDF9] dark:bg-[#221C18] shadow-[0_0_20px_rgba(234,88,12,0.28)]"
            : "border-[#E8DFD1] dark:border-[#362C26] bg-[#FFFDF9] dark:bg-[#221C18]"
        const ringColor = t.done ? "#4D7C0F" : urgent ? "#EA580C" : "#C2410C"

        return `<div class="inline-flex items-center gap-4 rounded-3xl border px-5 py-3 shadow-md transition-all ${cardTone}">
          <div class="relative w-14 h-14 shrink-0 flex items-center justify-center">
            <svg class="w-14 h-14 -rotate-90" viewBox="0 0 56 56">
              <circle cx="28" cy="28" r="${radius}" fill="none" stroke="currentColor" stroke-opacity="0.14" stroke-width="4"/>
              <circle cx="28" cy="28" r="${radius}" fill="none" stroke="${ringColor}" stroke-width="4" stroke-linecap="round"
                stroke-dasharray="${circumference.toFixed(1)}" stroke-dashoffset="${dashOffset}" class="transition-all duration-500"/>
            </svg>
            <span class="absolute text-xs font-bold">⏱</span>
          </div>
          <div class="flex flex-col">
            <span class="font-mono tabular-nums text-3xl sm:text-4xl font-bold leading-none tracking-tight">${formatTime(t.remaining)}</span>
            <div class="mt-2 flex items-center gap-1.5">
              <button type="button" data-action="click->cook-mode#toggleTimer" data-timer-id="${t.id}"
                class="px-2.5 py-1 rounded-full text-xs font-semibold border border-[#E8DFD1] dark:border-[#362C26] hover:border-[#C2410C] cursor-pointer">${t.running ? "⏸" : "▶"}</button>
              <button type="button" data-action="click->cook-mode#resetTimer" data-timer-id="${t.id}"
                class="px-2.5 py-1 rounded-full text-xs font-semibold border border-[#E8DFD1] dark:border-[#362C26] hover:border-[#C2410C] cursor-pointer">↺</button>
              <button type="button" data-action="click->cook-mode#removeTimer" data-timer-id="${t.id}"
                class="px-2.5 py-1 rounded-full text-xs font-semibold border border-[#E8DFD1] dark:border-[#362C26] hover:border-[#C2410C] cursor-pointer">×</button>
            </div>
          </div>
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
