import { Controller } from "@hotwired/stimulus"

const MAX_DIMENSION = 1200
const JPEG_QUALITY = 0.8

function compressImage(file) {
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
        canvas.getContext("2d").drawImage(img, 0, 0, width, height)
        resolve(canvas.toDataURL("image/jpeg", JPEG_QUALITY))
      }
      img.src = reader.result
    }
    reader.readAsDataURL(file)
  })
}

export default class extends Controller {
  static targets = ["keyInput", "urlInput", "externalUrlInput", "preview", "option", "tabBtn", "tabPanel", "fileName"]

  connect() {
    const hasCustomUrl = this.hasUrlInputTarget && this.urlInputTarget.value.trim().length > 0
    const initialTab = hasCustomUrl && !this.urlInputTarget.value.startsWith("data:image/") ? "url" : "gallery"
    this.activateTab(initialTab)
  }

  switchTab(event) {
    this.activateTab(event.currentTarget.dataset.tab)
  }

  activateTab(name) {
    this.tabBtnTargets.forEach((btn) => {
      const active = btn.dataset.tab === name
      btn.classList.toggle("bg-[#C2410C]", active)
      btn.classList.toggle("text-white", active)
      btn.classList.toggle("text-[#5C4F46]", !active)
    })
    this.tabPanelTargets.forEach((panel) => {
      panel.classList.toggle("hidden", panel.dataset.tab !== name)
    })
  }

  select(event) {
    const button = event.currentTarget
    const key = button.dataset.imageKey || ""
    const path = button.dataset.imagePath || "/images/recipes/default-dish.jpg"

    if (this.hasKeyInputTarget) this.keyInputTarget.value = key
    if (this.hasUrlInputTarget) this.urlInputTarget.value = ""
    if (this.hasExternalUrlInputTarget) this.externalUrlInputTarget.value = ""
    if (this.hasPreviewTarget) this.previewTarget.src = path

    this.optionTargets.forEach((opt) => {
      const active = opt.dataset.imageKey === key
      opt.classList.toggle("ring-2", active)
      opt.classList.toggle("ring-[#C2410C]", active)
      opt.classList.toggle("border-[#C2410C]", active)
    })
  }

  applyUrl(event) {
    const url = (event.target.value || "").trim()
    if (this.hasUrlInputTarget) this.urlInputTarget.value = url
    if (url.startsWith("https://") || url.startsWith("http://")) {
      if (this.hasPreviewTarget) this.previewTarget.src = url
    }
  }

  async uploadFile(event) {
    const file = event.target.files?.[0]
    if (!file || !file.type.startsWith("image/")) return

    try {
      const dataUrl = await compressImage(file)
      if (this.hasUrlInputTarget) this.urlInputTarget.value = dataUrl
      if (this.hasExternalUrlInputTarget) this.externalUrlInputTarget.value = ""
      if (this.hasPreviewTarget) this.previewTarget.src = dataUrl
      if (this.hasFileNameTarget) this.fileNameTarget.textContent = file.name
    } catch (_) {
      // Preserve previous valid preview
    }
  }
}
