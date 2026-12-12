import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["selectAll", "item", "counter", "deleteBtn", "idsContainer"]

  connect() {
    this.sync()
  }

  toggleAll(event) {
    const checked = event.currentTarget.checked
    this.itemTargets.forEach((cb) => { cb.checked = checked })
    this.sync()
  }

  toggleItem() {
    this.sync()
  }

  sync() {
    const total = this.itemTargets.length
    const selected = this.itemTargets.filter((cb) => cb.checked)
    const count = selected.length

    if (this.hasSelectAllTarget) {
      this.selectAllTarget.checked = total > 0 && count === total
      this.selectAllTarget.indeterminate = count > 0 && count < total
    }

    if (this.hasCounterTarget) {
      const tpl = this.counterTarget.dataset.template || "%{count}"
      this.counterTarget.textContent = tpl.replace("%{count}", count)
      this.counterTarget.classList.toggle("hidden", count === 0)
    }

    if (this.hasDeleteBtnTarget) {
      this.deleteBtnTarget.disabled = count === 0
    }

    if (this.hasIdsContainerTarget) {
      this.idsContainerTarget.innerHTML = selected
        .map((cb) => `<input type="hidden" name="food_ids[]" value="${cb.value}">`)
        .join("")
    }
  }
}
