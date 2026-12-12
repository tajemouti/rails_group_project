import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["loading", "photo", "photoInput", "photoCounter", "previewCard"]
  static values = {
    photos: { type: Array, default: [] },
    index: { type: Number, default: 0 }
  }

  connect() {
    this.handleEnd = () => this.hideLoading()
    this.element.addEventListener("turbo:submit-end", this.handleEnd)
    this.element.addEventListener("turbo:frame-load", this.handleEnd)
  }

  disconnect() {
    this.element.removeEventListener("turbo:submit-end", this.handleEnd)
    this.element.removeEventListener("turbo:frame-load", this.handleEnd)
  }

  showLoading() {
    if (this.hasLoadingTarget) this.loadingTarget.classList.remove("hidden")
  }

  hideLoading() {
    if (this.hasLoadingTarget) this.loadingTarget.classList.add("hidden")
  }

  swapPhoto() {
    const list = this.photosValue
    if (!Array.isArray(list) || list.length <= 1) return

    this.indexValue = (this.indexValue + 1) % list.length
    const nextUrl = list[this.indexValue]

    if (this.hasPhotoTarget) this.photoTarget.src = nextUrl
    if (this.hasPhotoInputTarget) this.photoInputTarget.value = nextUrl
    if (this.hasPhotoCounterTarget) {
      this.photoCounterTarget.textContent = `${this.indexValue + 1}/${list.length}`
    }
  }

  discard() {
    if (this.hasPreviewCardTarget) this.previewCardTarget.remove()
  }
}
