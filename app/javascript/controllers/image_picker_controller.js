import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "preview", "option"]

  select(event) {
    const button = event.currentTarget
    const key = button.dataset.imageKey || ""
    const path = button.dataset.imagePath || "/images/recipes/default-dish.jpg"

    if (this.hasInputTarget) this.inputTarget.value = key
    if (this.hasPreviewTarget) this.previewTarget.src = path

    this.optionTargets.forEach((opt) => {
      const active = opt.dataset.imageKey === key
      opt.classList.toggle("ring-2", active)
      opt.classList.toggle("ring-[#C2410C]", active)
      opt.classList.toggle("border-[#C2410C]", active)
    })
  }
}
