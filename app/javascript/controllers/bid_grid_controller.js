import { Controller } from "@hotwired/stimulus"
import React from "react"
import { createRoot } from "react-dom/client"
import BidGridApp from "../grid/BidGridApp"

// Glide Data Grid Stimulus island — mounts React DataEditor; all calc stays on the server.
export default class extends Controller {
  static targets = ["mount", "toolbar", "assemblySelect", "itemSelect", "status", "summaryBar"]
  static values = {
    authorUrl: String,
    url: String,
    insertUrl: String,
    duplicateUrl: String,
    csrf: String,
    frozen: Boolean,
    initial: Object,
  }

  connect() {
    if (!this.hasMountTarget) return
    this.root = createRoot(this.mountTarget)
    this.root.render(
      React.createElement(BidGridApp, {
        initialPayload: this.initialValue,
        gridUrl: this.urlValue,
        authorUrl: this.authorUrlValue,
        insertUrl: this.insertUrlValue,
        duplicateUrl: this.duplicateUrlValue,
        csrfToken: this.csrfValue,
        frozen: this.frozenValue,
        assemblySelect: this.hasAssemblySelectTarget ? this.assemblySelectTarget : null,
        itemSelect: this.hasItemSelectTarget ? this.itemSelectTarget : null,
        statusEl: this.hasStatusTarget ? this.statusTarget : null,
        summaryBarEl: this.hasSummaryBarTarget ? this.summaryBarTarget : null,
        onStatus: (msg) => {
          if (this.hasStatusTarget) {
            this.statusTarget.textContent = msg || ""
            this.statusTarget.classList.toggle(
              "failure",
              msg.includes("could not be confirmed") || !/^(Ready|Sav(ed|ing)|Focused|Duplicat(ed|ing)|Inserting|Assembly inserted)/.test(msg),
            )
          }
          const feedback = this.element.querySelector("#assembly-status")
          if (feedback) feedback.textContent = msg || ""
        },
      }),
    )
  }

  disconnect() {
    if (this.root) {
      this.root.unmount()
      this.root = null
    }
  }

  insertAssembly(event) {
    event.preventDefault()
    const assemblyId = this.assemblySelectTarget.value
    const bidItemId = this.itemSelectTarget.value
    if (!assemblyId || !bidItemId) {
      this.element.querySelector("#assembly-status").textContent = "Pick an assembly and bid item"
      return
    }
    if (typeof window.__bidGridInsertAssembly === "function") {
      window.__bidGridInsertAssembly(assemblyId, bidItemId).catch(() => {
        this.element.querySelector("#assembly-status").textContent = "Insert could not be confirmed"
      })
    }
  }

  duplicateActivity(event) {
    event.preventDefault()
    if (typeof window.__bidGridDuplicateActivity === "function") {
      window.__bidGridDuplicateActivity()
    }
  }
}
