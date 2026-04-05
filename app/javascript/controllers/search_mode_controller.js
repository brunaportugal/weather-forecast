import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["zipPanel", "cityPanel", "zipInput", "cityInput", "countryHidden"]

  connect() {
    this.sync()
  }

  sync() {
    const mode = this.element.querySelector('input[name="search_mode"]:checked')?.value || "zip"
    const isZip = mode === "zip"

    this.zipPanelTarget.classList.toggle("hidden", !isZip)
    this.cityPanelTarget.classList.toggle("hidden", isZip)

    if (this.hasZipInputTarget) {
      this.zipInputTarget.required = isZip
      this.zipInputTarget.disabled = !isZip
    }
    if (this.hasCityInputTarget) {
      this.cityInputTarget.required = !isZip
      this.cityInputTarget.disabled = isZip
    }
    if (this.hasCountryHiddenTarget) {
      this.countryHiddenTarget.required = true
    }
  }
}
