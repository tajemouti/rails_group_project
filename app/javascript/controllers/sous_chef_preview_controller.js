import { Controller } from "@hotwired/stimulus"

const MAX_DIMENSION = 1200
const JPEG_QUALITY = 0.8

function compressImageFile(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader()
    reader.onerror = () => reject(new Error("Read failed"))
    reader.onload = () => {
      const img = new Image()
      img.onerror = () => reject(new Error("Invalid image"))
      img.onload = () => {
        let { width, height } = img
        if (width > MAX_DIMENSION || height > MAX_DIMENSION) {
          const ratio = Math.min(MAX_DIMENSION / width, MAX_DIMENSION / height)
          width = Math.round(width * ratio)
          height = Math.round(height * ratio)
        }
        const canvas = document.createElement("canvas")
        canvas.width = width
        canvas.height = height
        const ctx = canvas.getContext("2d")
        ctx.drawImage(img, 0, 0, width, height)
        resolve(canvas.toDataURL("image/jpeg", JPEG_QUALITY))
      }
      img.src = reader.result
    }
    reader.readAsDataURL(file)
  })
}

export default class extends Controller {
  static targets = ["loading", "photo", "photoInput", "photoCounter", "previewCard", "urlInput", "uploadStatus"]
  static values = {
    photos: { type: Array, default: [] },
    index: { type: Number, default: 0 }
  }

  connect() {
    this.handleStart = (event) => {
      if (event.target?.dataset?.turboFrame === "ai_sous_chef_result") this.showLoading()
    }
    this.handleEnd = () => this.hideLoading()
    this.element.addEventListener("turbo:submit-start", this.handleStart)
    this.element.addEventListener("turbo:submit-end", this.handleEnd)
    this.element.addEventListener("turbo:frame-load", this.handleEnd)
  }

  disconnect() {
    this.element.removeEventListener("turbo:submit-start", this.handleStart)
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
    this.applyPhoto(nextUrl)
    if (this.hasPhotoCounterTarget) {
      this.photoCounterTarget.textContent = `${this.indexValue + 1}/${list.length}`
    }
  }

  applyCustomUrl(event) {
    const value = (event.target.value || "").trim()
    if (!value) return
    if (value.startsWith("https://") || value.startsWith("http://")) {
      this.applyPhoto(value)
    }
  }

  async uploadFile(event) {
    const file = event.target.files?.[0]
    if (!file || !file.type.startsWith("image/")) return

    try {
      const dataUrl = await compressImageFile(file)
      this.applyPhoto(dataUrl)
      if (this.hasUrlInputTarget) this.urlInputTarget.value = ""
      if (this.hasUploadStatusTarget) this.uploadStatusTarget.textContent = file.name
    } catch (_) {
      // Keep previous valid preview
    }
  }

  applyPhoto(url) {
    if (this.hasPhotoTarget) this.photoTarget.src = url
    if (this.hasPhotoInputTarget) this.photoInputTarget.value = url
  }

  discard() {
    if (this.hasPreviewCardTarget) this.previewCardTarget.remove()
  }
}
