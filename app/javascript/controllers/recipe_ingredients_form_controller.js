import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "template"]

  addRow(event) {
    event.preventDefault()
    if (!this.hasTemplateTarget || !this.hasContainerTarget) return
    const key = String(Date.now()) + String(Math.floor(Math.random() * 1000))
    const html = this.templateTarget.innerHTML.replace(/NEW_RECORD/g, key)
    this.containerTarget.insertAdjacentHTML("beforeend", html)
  }

  removeRow(event) {
    event.preventDefault()
    const row = event.currentTarget.closest("[data-ingredient-row]")
    if (!row) return

    const destroyInput = row.querySelector("input[data-destroy-field]")
    if (destroyInput) {
      destroyInput.value = "1"
      row.classList.add("hidden")
    } else {
      row.remove()
    }
  }
}
