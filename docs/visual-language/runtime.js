// Runs the saved screens. It fills each screen's template from its Component class,
// then adds what plain markup can't: status marks, the colored editor, focus, and the plane.
// It is prototype code, not app code.
class DCLogic {
  constructor(props) { this.props = props }
  setState(change) { Object.assign(this.state, change); this.redraw() }
}

document.addEventListener('DOMContentLoaded', () => {
  const root = document.querySelector('#screen')
  const template = document.querySelector('template')

  const source = document.querySelector('[data-logic]').textContent
  const Component = new Function('DCLogic', source + '\nreturn Component')(DCLogic)
  const component = new Component({})

  // Templates
  const literals = { true: true, false: false }
  const lookup = (path, scope) => path in literals ? literals[path] : path.split('.').reduce((value, key) => value?.[key], scope)
  const whole = (text) => text.match(/^\{\{\s*([\w.]+)\s*\}\}$/)?.[1]
  const fill = (text, scope) => text.replace(/\{\{\s*([\w.]+)\s*\}\}/g, (_, path) => lookup(path, scope) ?? '')
  // Each element gets one listener per event, which runs whatever handler the last redraw gave it
  const run = (event) => event.currentTarget.handlers[event.type]?.(event)
  const listen = (element, type) => element.addEventListener(type, run)
  const build = (node, scope) => {
    if (node.nodeType === Node.TEXT_NODE) return [document.createTextNode(fill(node.data, scope))]
    if (node.nodeType !== Node.ELEMENT_NODE) return []
    const children = (inner) => [...node.childNodes].flatMap((child) => build(child, inner))
    const tag = node.localName
    if (tag === 'sc-if') return lookup(whole(node.getAttribute('value')), scope) ? children(scope) : []
    if (tag === 'sc-for') {
      const list = lookup(whole(node.getAttribute('list')), scope) ?? []
      return list.flatMap((item) => children({ ...scope, [node.getAttribute('as')]: item }))
    }
    const element = node.cloneNode(false)
    element.append(...children(scope))
    element.handlers = {}
    for (const { name, value } of [...node.attributes]) {
      const path = whole(value)
      const result = path ? lookup(path, scope) : fill(value, scope)
      if (name.startsWith('on')) {
        element.removeAttribute(name)
        const type = tag === 'textarea' && name === 'onchange' ? 'input' : name.slice(2)
        element.handlers[type] = result
        listen(element, type)
      } else if (path && (name === 'value' || name === 'checked')) {
        element.removeAttribute(name)
        element[name] = result
      } else element.setAttribute(name, result ?? '')
    }
    return [element]
  }

  // Update the page in place, so typing, focus, and the flight carry on
  const alike = (a, b) => a.nodeName === b.nodeName && (a.nodeType !== 1 || (a.className === b.className && a.dataset.key === b.dataset.key && !(/^(A|BUTTON)$/.test(a.nodeName) && a.textContent !== b.textContent)))
  const morph = (from, to) => {
    const next = [...to.childNodes]
    next.forEach((fresh, i) => {
      const old = from.childNodes[i]
      if (!old) return from.append(fresh)
      if (!alike(old, fresh)) return old.replaceWith(fresh)
      if (old.nodeType === 3) { if (old.data !== fresh.data) old.data = fresh.data; return }
      if (old.nodeType !== 1) return
      for (const { name } of [...old.attributes]) if (!fresh.hasAttribute(name) && name !== 'inert') old.removeAttribute(name)
      for (const { name, value } of [...fresh.attributes]) if (old.getAttribute(name) !== value) old.setAttribute(name, value)
      old.handlers = fresh.handlers
      Object.keys(old.handlers ?? {}).forEach((type) => listen(old, type))
      if (old.localName === 'textarea' && old.value !== fresh.value) old.value = fresh.value
      if (old.type === 'checkbox') old.checked = fresh.checked
      if (!old.hasAttribute('data-keep')) morph(old, fresh)
    })
    while (from.childNodes.length > next.length) from.lastChild.remove()
  }

  // Status marks, chosen from the words
  const kind = (text) => /^(Met|All met|Done)$/.test(text) ? 'met'
    : /not met|\bbugs?\b.*$|^Not met|^Failed/.test(text) && !/^Stopped/.test(text) ? 'problem'
    : /^Stopped|^Not reached/.test(text) ? 'stopped'
    : /^(Running|Getting ready|Now|Drafting|\d+:\d+ so far)/.test(text) ? 'now'
    : /^(Never run|Needs a rerun|Waiting)/.test(text) ? 'never' : 'plain'
  const markStatus = () => {
    root.querySelectorAll('.st').forEach((el) => { el.dataset.is = kind(el.textContent.trim()) })
    root.querySelectorAll('.counts > span').forEach((el) => {
      const [, count, label] = el.textContent.trim().match(/^(\d+)\s+(.*)$/)
      el.dataset.is = count === '0' ? '' : label === 'met' ? 'met' : /bug|not met/.test(label) ? 'problem' : ''
    })
  }

  // Markdown colors
  const escape = (text) => text.replace(/&/g, '&amp;').replace(/</g, '&lt;')
  const color = (text, { saved, here } = {}) => {
    const old = saved?.split('\n')
    let section = false, steps = 0, expected = 0
    const html = text.split('\n').map((line, i) => {
      let name = 'ln', out = escape(line)
      if (/^#{1,6} /.test(line)) {
        name += ' heading'
        section = /^## \d+\./.test(line) || (section && !/^## /.test(line))
        out = out.replace(/^(#+)/, '<i>$1</i>')
      } else if (/^\s+- \*\*Expect:\*\*/.test(line)) {
        name += ' expect'
        if (section) expected++
        out = out.replace('**Expect:**', '<i>**</i><b>Expect:</b><i>**</i>').replace(/^(\s+)-/, '$1<i>-</i>')
      } else if (/^- /.test(line)) {
        if (section) steps++
        out = out.replace(/^-/, '<i>-</i>')
      }
      out = out.replace(/`([^`]+)`/g, '<i>`</i><code>$1</code><i>`</i>')
      if (old && line.trim() && !old.includes(line)) name += ' changed'
      if (i === here) name += ' here'
      return `<div class="${name}">${out || ' '}</div>`
    }).join('')
    const some = (count, word) => `${count} ${word}${count === 1 ? '' : 's'}`
    return { html, count: `${some(steps, 'step')}, ${some(expected, 'expected result')}` }
  }
  const paint = () => {
    const field = root.querySelector('textarea')
    if (field) {
      const here = document.activeElement === field ? field.value.slice(0, field.selectionStart).split('\n').length - 1 : -1
      const { html, count } = color(field.value, { saved: field.dataset.saved, here })
      root.querySelector('.sheet .colored').innerHTML = html
      root.querySelector('.save .count').textContent = count
      const note = root.querySelector('.save .state')
      note.toggleAttribute('data-unsaved', field.value !== field.dataset.saved)
      if (!field.ready) {
        field.ready = true
        for (const type of ['keyup', 'click', 'focus', 'blur']) field.addEventListener(type, paint)
        field.addEventListener('keydown', continueList)
      }
    }
    root.querySelectorAll('.copy').forEach((el) => { el.innerHTML = color(el.dataset.text).html })
  }
  // Enter carries a list on. Enter on an empty bullet ends it.
  const continueList = (event) => {
    const field = event.currentTarget, at = field.selectionStart
    if (event.key !== 'Enter' || event.shiftKey || event.isComposing || at !== field.selectionEnd) return
    const start = field.value.lastIndexOf('\n', at - 1) + 1
    const bullet = /^(\s*- )(.*)$/.exec(field.value.slice(start, at))
    if (!bullet) return
    event.preventDefault()
    if (bullet[2]) document.execCommand('insertText', false, '\n' + bullet[1])
    else { field.setSelectionRange(start, at); document.execCommand('delete') }
  }

  // The column with the focus. It starts at the rightmost list.
  let column = null
  const showFocus = () => {
    const lists = [...root.querySelectorAll('.side, .runs')]
    const name = column ?? (lists.at(-1)?.classList.contains('runs') ? 'runs' : 'side')
    lists.forEach((el) => el.toggleAttribute('data-focus', el.classList.contains(name)))
  }
  root.addEventListener('focusin', (event) => {
    const area = event.target.closest('.side, .runs, .main')
    if (!area) return
    column = area.classList.contains('side') ? 'side' : area.classList.contains('runs') ? 'runs' : 'main'
    showFocus()
  })

  // Dialogs take the focus and give it back
  let opener = null
  const manageDialog = () => {
    const veil = root.querySelector('.veil')
    // Everything but the dialog is out of reach, including the rest of the column that holds it
    root.querySelectorAll('.side, .runs, .main, .main > *').forEach((el) => { el.inert = !!veil && !el.contains(veil) })
    if (veil && !veil.ready) {
      veil.ready = true
      opener ??= document.activeElement
      ;(veil.querySelector('.pri') ?? veil.querySelector('.btn')).focus({ focusVisible: true })
    } else if (!veil && opener) {
      if (opener.isConnected && opener !== document.body) opener.focus()
      opener = null
    }
  }
  document.addEventListener('keydown', (event) => {
    const veil = root.querySelector('.veil')
    if (event.key === 'Escape' && veil) veil.querySelector('.btn').click()
  })

  // The plane
  let flights = [], wasReady = false, wasLive = false
  const fly = () => {
    flights = flights.filter((flight) => flight.el.isConnected || flight.stop())
    const now = { ready: false, live: false }
    root.querySelectorAll('[data-flight]').forEach((el) => {
      const scene = el.dataset.flight
      if (scene in now) now[scene] = true
      if (el.flight) return
      const canvas = document.createElement('canvas')
      canvas.setAttribute('role', 'img')
      canvas.setAttribute('aria-label', { ready: 'The monkey waits in its plane on the airfield', live: 'The monkey flies its plane over the sea. A lighthouse lights up for each finished step', report: 'The monkey and its parked plane' }[scene])
      el.append(canvas)
      const { clientWidth: width, clientHeight: height } = el
      const scale = scene === 'report' ? 2 : Math.max(3, Math.ceil(width / 330), Math.ceil(height / 100))
      const w = Math.ceil(width / scale), h = Math.ceil(height / scale)
      canvas.style.cssText = `width:${w * scale}px;height:${h * scale}px`
      const options = scene === 'report' ? { corner: true, once: true, land: wasLive && !root.querySelector('.runs .st[data-is="now"]'), quiet: /topped/.test(root.querySelector('h1').textContent) }
        : scene === 'live' ? { speed: 5, steps: 3, finished: 2, takeoff: wasReady, fly: wasReady ? null : [Math.round(w * .2), Math.round(w * .65)] }
        : { speed: 5 }
      el.flight = startFlight(el, { w, h, ...options }, FLIGHT_ART)
      flights.push({ el, stop: () => { el.flight.stop(); return false } })
    })
    wasReady = now.ready
    wasLive = now.live
  }

  component.redraw = () => {
    const fresh = document.createElement('div')
    fresh.append(...[...template.content.childNodes].flatMap((node) => build(node, component.renderVals())))
    morph(root, fresh)
    markStatus(); paint(); showFocus(); manageDialog(); fly()
  }
  component.redraw()
})
