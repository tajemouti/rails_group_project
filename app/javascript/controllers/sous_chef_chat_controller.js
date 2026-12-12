import { Controller } from "@hotwired/stimulus"

function escapeHtml(str) {
  return String(str)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
}

function formatMessageMarkdown(raw) {
  const escaped = escapeHtml(raw || "")
  const withBold = escaped.replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>")
  const lines = withBold.split(/\r?\n/)
  const html = []
  let inList = false

  lines.forEach((line) => {
    const bullet = line.match(/^\s*[-*•]\s+(.+)$/)
    if (bullet) {
      if (!inList) {
        html.push('<ul class="list-disc ps-5 space-y-1 my-1.5">')
        inList = true
      }
      html.push(`<li>${bullet[1]}</li>`)
    } else {
      if (inList) {
        html.push("</ul>")
        inList = false
      }
      if (line.trim().length > 0) {
        html.push(`<p class="mb-1.5 last:mb-0">${line}</p>`)
      }
    }
  })

  if (inList) html.push("</ul>")
  return html.join("")
}

export default class extends Controller {
  static values = {
    chatUrl: String,
    generateUrl: String,
    recipeId: String,
    greeting: String,
    chefLabel: { type: String, default: "AI Sous-Chef" },
    emptyError: { type: String, default: "Please type a question or dish idea first." }
  }

  static targets = [
    "messages", "input", "sendBtn", "generateBtn",
    "typing", "errorBox", "recipeInput", "recipeForm"
  ]

  connect() {
    this.history = []
    this.sending = false
    this.syncButtons()
  }

  syncButtons() {
    const hasText = this.hasInputTarget && this.inputTarget.value.trim().length > 0
    const disabled = !hasText || this.sending || !navigator.onLine
    if (this.hasSendBtnTarget) this.sendBtnTarget.disabled = disabled
    if (this.hasGenerateBtnTarget) this.generateBtnTarget.disabled = disabled
  }

  useSuggestion(event) {
    const prompt = event.currentTarget.dataset.prompt || ""
    if (!prompt || !this.hasInputTarget) return
    this.inputTarget.value = prompt
    this.syncButtons()
    this.sendMessage()
  }

  handleKeydown(event) {
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault()
      this.sendMessage()
    }
  }

  clearChat() {
    this.history = []
    if (this.hasMessagesTarget) {
      this.messagesTarget.innerHTML = ""
      this.appendAssistantBubble(this.greetingValue, "ai")
    }
    this.clearError()
  }

  triggerGenerateRecipe(event) {
    event.preventDefault()
    const prompt = this.hasInputTarget ? this.inputTarget.value.trim() : ""
    if (!prompt) {
      this.showError(this.emptyErrorValue)
      return
    }
    this.clearError()
    if (this.hasRecipeInputTarget && this.hasRecipeFormTarget) {
      this.recipeInputTarget.value = prompt
      this.recipeFormTarget.requestSubmit()
    }
  }

  async sendMessage(event) {
    if (event) event.preventDefault()
    if (this.sending || !this.hasInputTarget) return

    const text = this.inputTarget.value.trim()
    if (!text) {
      this.showError(this.emptyErrorValue)
      return
    }

    this.clearError()
    this.appendUserBubble(text)
    this.inputTarget.value = ""
    this.sending = true
    this.syncButtons()
    this.setThinking(true)

    try {
      const csrf = document.querySelector("meta[name='csrf-token']")?.content || ""
      const res = await fetch(this.chatUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrf
        },
        body: JSON.stringify({
          message: text,
          history: this.history.slice(-10),
          recipe_id: this.recipeIdValue || null
        }),
        credentials: "same-origin"
      })

      const data = await res.json().catch(() => ({}))
      if (!res.ok) {
        this.showError(data.error || this.emptyErrorValue)
        return
      }

      const reply = data.reply || ""
      this.history.push({ role: "user", content: text })
      this.history.push({ role: "assistant", content: reply })
      this.appendAssistantBubble(reply, data.source || "ai")
    } catch (_) {
      this.showError(this.emptyErrorValue)
    } finally {
      this.sending = false
      this.setThinking(false)
      this.syncButtons()
    }
  }

  setThinking(active) {
    if (this.hasTypingTarget) {
      this.typingTarget.classList.toggle("hidden", !active)
      if (active) this.scrollToBottom()
    }
    this.element.classList.toggle("ethereal-thinking", active)
  }

  appendUserBubble(text) {
    if (!this.hasMessagesTarget) return
    const div = document.createElement("div")
    div.className = "flex justify-end"
    div.innerHTML = `<div class="max-w-[85%] rounded-2xl rounded-ee-sm bg-[#C2410C] text-white px-4 py-2.5 text-sm leading-relaxed shadow-sm">${escapeHtml(text)}</div>`
    this.messagesTarget.appendChild(div)
    this.scrollToBottom()
  }

  appendAssistantBubble(text, source) {
    if (!this.hasMessagesTarget) return
    const tone = source === "status"
      ? "border-amber-500/40 bg-amber-500/10 text-[#1F1916] dark:text-[#F7F3EC]"
      : "border-[#E8DFD1] dark:border-[#362C26] bg-[#FFFDF9] dark:bg-[#221C18] text-[#1F1916] dark:text-[#F7F3EC]"

    const div = document.createElement("div")
    div.className = "flex items-start gap-2.5"
    div.innerHTML = `
      <img src="/favicon.svg?v=2" alt="" class="w-7 h-7 rounded-full shrink-0 mt-0.5 shadow-sm">
      <div class="max-w-[88%] rounded-2xl rounded-es-sm border px-4 py-3 text-sm leading-relaxed shadow-sm ${tone}">
        <span class="block text-[10px] font-semibold uppercase tracking-wider text-[#4D7C0F] dark:text-[#84CC16] mb-1">${escapeHtml(this.chefLabelValue)}</span>
        <div class="prose-sm">${formatMessageMarkdown(text)}</div>
      </div>`
    this.messagesTarget.appendChild(div)
    this.scrollToBottom()
  }

  showError(msg) {
    if (!this.hasErrorBoxTarget) return
    this.errorBoxTarget.textContent = msg
    this.errorBoxTarget.classList.remove("hidden")
  }

  clearError() {
    if (!this.hasErrorBoxTarget) return
    this.errorBoxTarget.textContent = ""
    this.errorBoxTarget.classList.add("hidden")
  }

  scrollToBottom() {
    if (this.hasMessagesTarget) {
      this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
    }
  }
}
