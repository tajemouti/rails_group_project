import { Controller } from "@hotwired/stimulus"

function escapeHtml(str) {
  return String(str || "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
}

export default class extends Controller {
  static values = {
    searchUrl: String,
    importUrl: String,
    localHeading: { type: String, default: "In Recipe Atelier" },
    remoteHeading: { type: String, default: "Global Catalog (TheMealDB)" },
    importingLabel: { type: String, default: "Importing & translating…" },
    noResultsLabel: { type: String, default: "No matching dishes found" },
    importCta: { type: String, default: "Import" }
  }

  static targets = ["input", "cuisine", "difficulty", "maxTime", "dropdown", "spinner", "results"]

  connect() {
    this.timer = null
    this.abortController = null
    this.activeIndex = -1
    this.onDocClick = (e) => {
      if (!this.element.contains(e.target)) this.hideDropdown()
    }
    document.addEventListener("click", this.onDocClick)
  }

  disconnect() {
    if (this.timer) window.clearTimeout(this.timer)
    if (this.abortController) this.abortController.abort()
    document.removeEventListener("click", this.onDocClick)
  }

  onInput() {
    const q = this.hasInputTarget ? this.inputTarget.value.trim() : ""
    if (this.timer) window.clearTimeout(this.timer)
    if (q.length < 2) {
      this.hideDropdown()
      return
    }
    this.timer = window.setTimeout(() => this.performSearch(q), 300)
  }

  onKeydown(event) {
    if (!this.hasDropdownTarget || this.dropdownTarget.classList.contains("hidden")) return
    const items = Array.from(this.dropdownTarget.querySelectorAll("[data-search-item]"))
    if (event.key === "Escape") {
      this.hideDropdown()
    } else if (event.key === "ArrowDown" && items.length > 0) {
      event.preventDefault()
      this.activeIndex = (this.activeIndex + 1) % items.length
      this.highlightItem(items)
    } else if (event.key === "ArrowUp" && items.length > 0) {
      event.preventDefault()
      this.activeIndex = (this.activeIndex - 1 + items.length) % items.length
      this.highlightItem(items)
    } else if (event.key === "Enter" && this.activeIndex >= 0 && items[this.activeIndex]) {
      event.preventDefault()
      items[this.activeIndex].click()
    }
  }

  highlightItem(items) {
    items.forEach((el, i) => {
      el.classList.toggle("bg-[#C2410C]/10", i === this.activeIndex)
      el.classList.toggle("dark:bg-[#FB923C]/15", i === this.activeIndex)
    })
  }

  async performSearch(q) {
    if (this.abortController) this.abortController.abort()
    this.abortController = new AbortController()
    this.activeIndex = -1
    this.showDropdown()
    this.setLoading(true)

    try {
      const params = new URLSearchParams({ q })
      if (this.hasCuisineTarget && this.cuisineTarget.value) params.set("cuisine", this.cuisineTarget.value)
      if (this.hasDifficultyTarget && this.difficultyTarget.value) params.set("difficulty", this.difficultyTarget.value)
      if (this.hasMaxTimeTarget && this.maxTimeTarget.value) params.set("max_time", this.maxTimeTarget.value)

      const res = await fetch(`${this.searchUrlValue}?${params.toString()}`, {
        headers: { Accept: "application/json" },
        signal: this.abortController.signal
      })
      if (!res.ok) return
      const data = await res.json()
      this.renderResults(data.local || [], data.remote || [])
    } catch (err) {
      if (err.name !== "AbortError") this.hideDropdown()
    } finally {
      this.setLoading(false)
    }
  }

  renderResults(local, remote) {
    if (!this.hasResultsTarget) return
    if (local.length === 0 && remote.length === 0) {
      this.resultsTarget.innerHTML = `<p class="px-4 py-5 text-center text-xs text-[#5C4F46] dark:text-[#B8ACA0]">${escapeHtml(this.noResultsLabelValue)}</p>`
      return
    }

    const sections = []
    if (local.length > 0) {
      sections.push(`
        <div class="p-2">
          <p class="px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-[#4D7C0F] dark:text-[#84CC16]">${escapeHtml(this.localHeadingValue)}</p>
          ${local.map((r) => `
            <a href="${escapeHtml(r.url)}" data-search-item
               class="flex items-center gap-3 px-2.5 py-2 rounded-xl hover:bg-[#FBF8F3] dark:hover:bg-[#161210] transition-colors">
              <img src="${escapeHtml(r.image_url)}" alt="" class="w-10 h-10 rounded-lg object-cover shrink-0">
              <div class="min-w-0 flex-1">
                <p class="text-sm font-semibold text-[#1F1916] dark:text-[#F7F3EC] truncate">${escapeHtml(r.name)}</p>
                <p class="text-[11px] text-[#5C4F46] dark:text-[#B8ACA0]">${escapeHtml(r.cuisine)} · ${r.total_time} min</p>
              </div>
            </a>
          `).join("")}
        </div>
      `)
    }

    if (remote.length > 0) {
      sections.push(`
        <div class="p-2 border-t border-[#E8DFD1] dark:border-[#362C26]">
          <p class="px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-[#C2410C] dark:text-[#FB923C]">✦ ${escapeHtml(this.remoteHeadingValue)}</p>
          ${remote.map((m) => `
            <button type="button" data-search-item data-action="click->live-search#importRemote" data-meal-id="${escapeHtml(m.id_meal)}"
                    class="w-full text-start flex items-center gap-3 px-2.5 py-2 rounded-xl hover:bg-[#FBF8F3] dark:hover:bg-[#161210] cursor-pointer transition-colors">
              <img src="${escapeHtml(m.image_url)}" alt="" class="w-10 h-10 rounded-lg object-cover shrink-0">
              <div class="min-w-0 flex-1">
                <p class="text-sm font-semibold text-[#1F1916] dark:text-[#F7F3EC] truncate">${escapeHtml(m.name)}</p>
                <p class="text-[11px] text-[#5C4F46] dark:text-[#B8ACA0]">${escapeHtml(m.localized_cuisine)}</p>
              </div>
              <span class="px-2.5 py-1 rounded-full text-[11px] font-semibold bg-[#C2410C]/12 text-[#C2410C] dark:bg-[#FB923C]/15 dark:text-[#FB923C] shrink-0">
                + ${escapeHtml(this.importCtaValue)}
              </span>
            </button>
          `).join("")}
        </div>
      `)
    }

    this.resultsTarget.innerHTML = sections.join("")
  }

  async importRemote(event) {
    event.preventDefault()
    const btn = event.currentTarget
    const idMeal = btn.dataset.mealId
    if (!idMeal) return

    btn.disabled = true
    btn.innerHTML = `<span class="text-xs font-semibold text-[#C2410C] dark:text-[#FB923C] px-2 py-2">⏳ ${escapeHtml(this.importingLabelValue)}</span>`

    try {
      const csrf = document.querySelector("meta[name='csrf-token']")?.content || ""
      const res = await fetch(this.importUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrf
        },
        body: JSON.stringify({ id_meal: idMeal }),
        credentials: "same-origin"
      })
      const data = await res.json().catch(() => ({}))
      if (res.ok && data.url) {
        if (window.Turbo?.visit) {
          window.Turbo.visit(data.url)
        } else {
          window.location.href = data.url
        }
      } else {
        this.hideDropdown()
      }
    } catch (_) {
      this.hideDropdown()
    }
  }

  showDropdown() {
    if (this.hasDropdownTarget) this.dropdownTarget.classList.remove("hidden")
  }

  hideDropdown() {
    if (this.hasDropdownTarget) this.dropdownTarget.classList.add("hidden")
  }

  setLoading(active) {
    if (this.hasSpinnerTarget) this.spinnerTarget.classList.toggle("hidden", !active)
  }
}
