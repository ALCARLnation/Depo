// One writer per mounted estimate. Never retry an ambiguous POST.
export function createWriteQueue(version, transport = fetch) {
  let tail = Promise.resolve()
  let blocked = false
  let pending = 0
  function send(url, options) {
    pending++
    const request = tail.then(async () => {
      if (blocked) throw new Error("Reload to verify changes before saving again.")
      try {
        const response = await transport(url, {
          ...options,
          headers: { ...options.headers, "X-Grid-Version": version },
        })
        const json = await response.json()
        if (response.ok) {
          if (!json.grid_version) throw new Error("Missing revision version")
          version = json.grid_version
        } else if (response.status !== 422) {
          blocked = true
        }
        return { ok: response.ok, json }
      } catch (error) {
        blocked = true
        throw new Error("Save could not be confirmed. Reload to verify.", { cause: error })
      } finally {
        pending--
      }
    })
    tail = request.catch(() => {})
    return request
  }
  return { send, busy: () => !blocked && pending > 0 }
}
