import { Controller } from "@hotwired/stimulus"

const INITIAL_LIST_PEEK = 8

export default class extends Controller {
  static targets = ["hidden", "search", "list", "row"]

  connect() {
    if (this.searchTarget.value && this.hiddenTarget.value) {
      this.selectedLabel = this.searchTarget.value
    }
  }

  disconnect() {
    if (this._outsideClick) {
      document.removeEventListener("click", this._outsideClick)
    }
  }

  open() {
    this.listTarget.removeAttribute("hidden")
    this.filter()
    setTimeout(() => {
      this._outsideClick = (event) => {
        if (!this.element.contains(event.target)) {
          this.close()
        }
      }
      document.addEventListener("click", this._outsideClick)
    }, 0)
  }

  close() {
    this.listTarget.setAttribute("hidden", "")
    if (this._outsideClick) {
      document.removeEventListener("click", this._outsideClick)
      this._outsideClick = null
    }
  }

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()
    if (this.listTarget.hasAttribute("hidden")) {
      this.searchTarget.focus()
    } else {
      this.close()
    }
  }

  onSearchInput() {
    if (this.searchTarget.value !== this.selectedLabel) {
      this.hiddenTarget.value = ""
      this.selectedLabel = null
    }
    this.filter()
  }

  filter() {
    const searchQuery = this.searchTarget.value.toLowerCase().trim()

    this.rowTargets.forEach((row, index) => {
      const label = (row.dataset.label || "").toLowerCase()
      let hide
      if (searchQuery.length > 0) {
        hide = !label.includes(searchQuery)
      } else {
        hide = index >= INITIAL_LIST_PEEK
      }
      if (hide) {
        row.setAttribute("hidden", "")
      } else {
        row.removeAttribute("hidden")
      }
    })
  }

  select(event) {
    const { currentTarget: btn } = event
    this.hiddenTarget.value = btn.dataset.code
    this.searchTarget.value = btn.dataset.label
    this.selectedLabel = btn.dataset.label
    this.close()
  }

  onKeydown(event) {
    if (event.key !== "Escape") return
    if (this.listTarget.hasAttribute("hidden")) return

    event.preventDefault()
    this.close()
  }
}
