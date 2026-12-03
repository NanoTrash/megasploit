import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["source", "trigger"]

  disconnect() {
    clearTimeout(this.resetTimer)
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.sourceTarget.textContent)
      this.showStatus("Copied")
    } catch {
      const selection = window.getSelection()
      const range = document.createRange()
      range.selectNodeContents(this.sourceTarget)
      selection.removeAllRanges()
      selection.addRange(range)
      this.showStatus("Selected — press Ctrl+C")
    }
  }

  showStatus(message) {
    this.triggerTarget.textContent = message
    clearTimeout(this.resetTimer)
    this.resetTimer = setTimeout(() => {
      this.triggerTarget.textContent = "Copy"
    }, 2500)
  }
}
