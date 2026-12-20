// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "./controllers"

document.addEventListener("click", (event) => {
  document.querySelectorAll("header details[open], .modes details[open]").forEach((menu) => {
    if (!menu.contains(event.target) || event.target.closest("button,a")) menu.open = false
  })
  const trigger = event.target.closest("[data-dialog]")
  if (trigger) document.getElementById(trigger.dataset.dialog)?.showModal()
})
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape")
    document.querySelectorAll("header details,.modes details").forEach((menu) => (menu.open = false))
})
