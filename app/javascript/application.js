// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import { Turbo } from "@hotwired/turbo-rails"
import "controllers"

const brandedConfirm = (message) => {
  if (typeof window.__raConfirm === "function") {
    return window.__raConfirm(message)
  }
  return Promise.resolve(true)
}

if (Turbo?.config?.forms) {
  Turbo.config.forms.confirm = brandedConfirm
} else if (typeof Turbo?.setConfirmMethod === "function") {
  Turbo.setConfirmMethod(brandedConfirm)
}
