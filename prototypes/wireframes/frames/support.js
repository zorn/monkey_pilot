// Stand-in for the design canvas runtime, so the frames open from the repo.
// It fills {{holes}}, sc-if, and sc-for from each frame's Component class.
class DCLogic {
  constructor(props) { this.props = props }
  setState(change) { Object.assign(this.state, change); this.redraw() }
}

document.addEventListener('DOMContentLoaded', () => {
  const root = document.querySelector('x-dc')
  root.querySelectorAll('helmet style').forEach((style) => document.head.append(style))
  root.querySelector('helmet')?.remove()
  const template = document.createElement('template')
  template.innerHTML = root.innerHTML

  const source = document.querySelector('[data-dc-script]').textContent
  const Component = new Function('DCLogic', source + '\nreturn Component')(DCLogic)
  const component = new Component({})

  const literals = { true: true, false: false }
  const lookup = (path, scope) => path in literals ? literals[path] : path.split('.').reduce((value, key) => value?.[key], scope)
  const whole = (text) => text.match(/^\{\{\s*([\w.]+)\s*\}\}$/)?.[1]
  const fill = (text, scope) => text.replace(/\{\{\s*([\w.]+)\s*\}\}/g, (_, path) => lookup(path, scope) ?? '')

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
    for (const { name, value } of [...node.attributes]) {
      const path = whole(value)
      const result = path ? lookup(path, scope) : fill(value, scope)
      if (name.startsWith('on')) {
        element.removeAttribute(name)
        const typed = tag === 'textarea' && name === 'onchange'
        element.addEventListener(typed ? 'input' : name.slice(2), result)
      } else if (path && (name === 'value' || name === 'checked')) {
        element.removeAttribute(name)
        element[name] = result
      } else element.setAttribute(name, result)
    }
    return [element]
  }

  component.redraw = () => {
    const old = root.querySelector('textarea')
    const typing = old && document.activeElement === old && [old.selectionStart, old.selectionEnd, old.scrollTop]
    root.replaceChildren(...[...template.content.childNodes].flatMap((node) => build(node, component.renderVals())))
    const field = root.querySelector('textarea')
    if (typing && field) {
      field.focus()
      field.setSelectionRange(typing[0], typing[1])
      field.scrollTop = typing[2]
    }
  }
  component.redraw()
})
