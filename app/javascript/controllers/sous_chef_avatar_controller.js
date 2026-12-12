import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["scene", "stage"]

  connect() {
    this.reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    this.onSubmitStart = (event) => {
      if (event.target?.dataset?.turboFrame === "ai_sous_chef_result") {
        this.setThinking(true)
      }
    }
    this.onSubmitEnd = () => this.setThinking(false)

    this.element.addEventListener("turbo:submit-start", this.onSubmitStart)
    this.element.addEventListener("turbo:submit-end", this.onSubmitEnd)
    this.element.addEventListener("turbo:frame-load", this.onSubmitEnd)
  }

  disconnect() {
    this.element.removeEventListener("turbo:submit-start", this.onSubmitStart)
    this.element.removeEventListener("turbo:submit-end", this.onSubmitEnd)
    this.element.removeEventListener("turbo:frame-load", this.onSubmitEnd)
  }

  tilt(event) {
    if (this.reducedMotion || !this.hasSceneTarget) return

    const rect = this.element.getBoundingClientRect()
    const relX = (event.clientX - rect.left) / rect.width - 0.5
    const relY = (event.clientY - rect.top) / rect.height - 0.5
    const rotateY = (relX * 26).toFixed(2)
    const rotateX = (-relY * 20).toFixed(2)

    this.sceneTarget.style.transform = `rotateX(${rotateX}deg) rotateY(${rotateY}deg)`
  }

  resetTilt() {
    if (!this.hasSceneTarget) return
    this.sceneTarget.style.transform = "rotateX(0deg) rotateY(0deg)"
  }

  setThinking(active) {
    if (!this.hasStageTarget) return
    this.stageTarget.classList.toggle("sous-chef-thinking", active)
  }
}
