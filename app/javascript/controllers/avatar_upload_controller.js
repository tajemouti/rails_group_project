import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["urlInput", "previewImg", "fallbackInitials", "status"]

  handleFile(event) {
    const file = event.target.files?.[0]
    if (!file || !file.type.startsWith("image/")) return

    const reader = new FileReader()
    reader.onload = (e) => {
      const img = new Image()
      img.onload = () => {
        const maxDim = 400
        let { width, height } = img
        if (width > maxDim || height > maxDim) {
          const ratio = Math.min(maxDim / width, maxDim / height)
          width = Math.round(width * ratio)
          height = Math.round(height * ratio)
        }
        const canvas = document.createElement("canvas")
        canvas.width = width
        canvas.height = height
        const ctx = canvas.getContext("2d")
        ctx.drawImage(img, 0, 0, width, height)
        const dataUrl = canvas.toDataURL("image/jpeg", 0.82)
        this.applyPreview(dataUrl)
        if (this.hasUrlInputTarget) this.urlInputTarget.value = dataUrl
        if (this.hasStatusTarget) this.statusTarget.textContent = "✓"
      }
      img.src = e.target.result
    }
    reader.readAsDataURL(file)
  }

  handleUrlInput() {
    const val = this.urlInputTarget?.value?.trim() || ""
    if (val.startsWith("https://") || val.startsWith("http://") || val.startsWith("data:image/")) {
      this.applyPreview(val)
    } else if (val === "") {
      this.clearPreview()
    }
  }

  applyPreview(src) {
    if (this.hasPreviewImgTarget) {
      this.previewImgTarget.src = src
      this.previewImgTarget.classList.remove("hidden")
    }
    if (this.hasFallbackInitialsTarget) {
      this.fallbackInitialsTarget.classList.add("hidden")
    }
  }

  clearPreview() {
    if (this.hasPreviewImgTarget) {
      this.previewImgTarget.src = ""
      this.previewImgTarget.classList.add("hidden")
    }
    if (this.hasFallbackInitialsTarget) {
      this.fallbackInitialsTarget.classList.remove("hidden")
    }
  }
}
