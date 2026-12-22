/*
 * Turns the blues in Steam's own styles into the greys of the rice, in every window and web page.
 *
 * It does not list Steam's classes, which change with its updates. It reads each stylesheet, keeps the
 * rules that hold a Steam blue, rewrites their colours as mixes of --rs-bg and --rs-fg, and puts the
 * result right after the original sheet, so specificity and order stay Steam's. The mixes follow the
 * background switch by themselves. Pictures, greens, reds and other colours are left alone.
 */
(function rice() {
	if (window.__riceRecolor) return;
	// sent to a web page before it has any content: wait for its first element
	if (!document.documentElement) {
		new MutationObserver((l, mo) => { if (document.documentElement) { mo.disconnect(); rice(); } }).observe(document, { childList: true });
		return;
	}
	// nothing of ours on sign-in and payment pages
	if (/^(checkout|login)\./.test(location.hostname) || /^\/(login|join|checkout)\b/.test(location.pathname)) return;
	window.__riceRecolor = true;
	const root = document.documentElement;
	const web = /(^|\.)(steampowered|steamcommunity)\.com$/.test(location.hostname);
	let W = null;
	try { W = !web && window.opener && window.opener.SteamClient ? window.opener : null; } catch (e) { /* another origin */ }
	// shared by all windows of the client: rewritten sheets and the chosen background
	const shared = W ? (W.__rice = W.__rice || { css: {}, bg: null }) : { css: {}, bg: null };

	// A page may refuse <style> (Content-Security-Policy); a sheet made by script is still allowed.
	const allowed = st => {
		if (st.sheet || !st.isConnected) return;
		const sheet = new CSSStyleSheet();
		sheet.replaceSync(st.textContent);
		document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
	};

	/* --- Background --------------------------------------------------------------- */
	const setBg = v => { root.dataset.rsBg = v === 'gray' ? 'gray' : 'black'; };
	const readBg = async () => {
		const M = (W && W.Millennium) || window.Millennium;
		if (!M || !M.callServerMethod) return null;
		const r = await M.callServerMethod('core', 'Core_GetBackendConfig', []);
		const t = (typeof r === 'string' ? JSON.parse(r) : r).themes || {};
		return ((t.conditions || {})[t.activeTheme] || {}).Background || null;
	};
	// main.js of the theme sends web pages the choice and the styles along with this script
	if (window.__riceWeb) {
		shared.bg = window.__riceWeb.bg;
		const st = document.createElement('style');
		st.dataset.rice = '';
		st.textContent = window.__riceWeb.css;
		(document.head || root).append(st);
		allowed(st);
	}
	// for main.js: did it work here?
	if (web) window.__riceLook = () => ({
		bg: root.dataset.rsBg || '', styled: getComputedStyle(root).getPropertyValue('--rs-bg').trim(),
		body: document.body ? getComputedStyle(document.body).backgroundColor : '', sheets: document.styleSheets.length,
		rice: document.querySelectorAll('style[data-rice]').length, adopted: document.adoptedStyleSheets.length,
		unread: Object.keys(waiting).length, painted: blocked.length, seen: document.visibilityState, state: document.readyState,
	});
	if (shared.bg) setBg(shared.bg);
	else readBg().then(v => { if (v && !shared.bg) { shared.bg = v; setBg(v); } }).catch(() => { /* gray.css decides */ });
	if (W) {
		const on = () => setBg(shared.bg);
		W.addEventListener('rice-bg', on);
		window.addEventListener('pagehide', () => W.removeEventListener('rice-bg', on));
		const focus = () => root.classList.toggle('rs-blur', !document.hasFocus());
		window.addEventListener('focus', focus);
		window.addEventListener('blur', focus);
		focus();
	}

	/* --- Colours ------------------------------------------------------------------- */
	const line = (points, x) => {
		for (let i = 1; i < points.length; i++) {
			const [x0, y0] = points[i - 1];
			const [x1, y1] = points[i];
			if (x <= x1) return y0 + (y1 - y0) * Math.max(0, x - x0) / (x1 - x0);
		}
		return points[points.length - 1][1];
	};
	// lightness of the blue -> share of --rs-fg in the grey
	const SURFACE = [[0, 0], [0.13, 0], [0.17, 4], [0.28, 11], [0.44, 26], [0.57, 50], [0.75, 76], [1, 100]];
	const TEXT = [[0, 0], [0.2, 20], [0.44, 54], [0.57, 62], [0.75, 78], [0.88, 92], [1, 100]];
	// null: not a Steam blue, keep it
	const gray = (r, g, b, a, kind) => {
		const max = Math.max(r, g, b);
		const min = Math.min(r, g, b);
		const c = max - min;
		if (c < 5) return null;
		const h = max === b ? 240 + 60 * (r - g) / c : max === g ? 120 + 60 * (b - r) / c : 60 * (g - b) / c;
		const slate = c < 90 && h > 185 && h < 270;
		if (!slate && !(h > 193 && h < 235)) return null;
		const l = (max + min) / 510;
		let p;
		if (c > 105 && max > 140) p = kind === 'text' ? 100 : kind === 'line' ? 70 : kind === 'any' ? 50 : 30;
		else p = line(kind === 'text' || (kind === 'any' && l > 0.5) ? TEXT : SURFACE, l);
		if (kind === 'line') p = Math.max(p, 10);
		const mix = p < 0.5 ? 'var(--rs-bg)' : `color-mix(in srgb, var(--rs-fg) ${Math.round(p)}%, var(--rs-bg))`;
		return a >= 0.995 ? mix : `color-mix(in srgb, ${mix} ${+(a * 100).toFixed(1)}%, transparent)`;
	};
	const num = (s, of) => (s.endsWith('%') ? parseFloat(s) / 100 * of : parseFloat(s));
	const hsl = (h, s, l) => {
		const f = n => { const k = (n + h / 30) % 12; return Math.round(255 * (l - s * Math.min(l, 1 - l) * Math.max(-1, Math.min(k - 3, 9 - k, 1)))); };
		return [f(0), f(8), f(4)];
	};
	const COLOR = /#([0-9a-f]{8}|[0-9a-f]{6}|[0-9a-f]{3,4})\b|\b(rgb|hsl)a?\(\s*([\d.]+)(?:deg)?[\s,]+([\d.]+%?)[\s,]+([\d.]+%?)(?:[\s,/]+([\d.]+%?))?\s*\)/gi;
	const recolor = (value, kind) => value.replace(COLOR, (all, hex, fn, x, y, z, w) => {
		let rgb;
		let a = 1;
		if (hex) {
			if (hex.length < 5) hex = hex.replace(/./g, '$&$&');
			rgb = [0, 2, 4].map(i => parseInt(hex.slice(i, i + 2), 16));
			if (hex.length === 8) a = parseInt(hex.slice(6), 16) / 255;
		} else {
			rgb = fn.toLowerCase() === 'rgb' ? [num(x, 255), num(y, 255), num(z, 255)] : hsl(parseFloat(x), num(y, 1), num(z, 1));
			if (w) a = num(w, 1);
		}
		return gray(...rgb, a, kind) || all;
	});
	const kindOf = p => (p.startsWith('--') ? 'any' : /^(color|fill|stroke|caret-color|-webkit-text)/.test(p) || p.startsWith('text-') ? 'text' : /border|outline/.test(p) ? 'line' : 'surface');

	/* --- Rules ---------------------------------------------------------------------- */
	// "a: b; c: url(x;y)" -> [[a, b], ...]
	const declarations = text => {
		const out = [];
		let depth = 0;
		let quote = '';
		let from = 0;
		for (let i = 0; i <= text.length; i++) {
			const ch = text[i];
			if (quote) { if (ch === '\\') i++; else if (ch === quote) quote = ''; if (i < text.length) continue; }
			if (ch === '"' || ch === "'") quote = ch;
			else if (ch === '(') depth++;
			else if (ch === ')') depth--;
			else if (i >= text.length || (ch === ';' && !depth)) {
				const d = text.slice(from, i);
				const at = d.indexOf(':');
				if (at > 0) out.push([d.slice(0, at).trim(), d.slice(at + 1).trim()]);
				from = i + 1;
			}
		}
		return out;
	};
	// Pictures of Valve's own pages that are only a blue backdrop. Game art lives elsewhere and stays.
	const BACKDROP = /url\((["']?)[^"')]*\/public\/[^"')]*(?:bg|backg|gradient|body_top|glow|spotlight|cluster|blue)[^"')]*\1\)/gi;
	const absolute = (value, base) => (base ? value.replace(/url\((["']?)(?!data:|https?:|blob:|#|\/\/)([^"')]+)\1\)/g, (all, q, u) => {
		try { return `url("${new URL(u, base).href}")`; } catch (e) { return all; }
	}) : value);
	const SANS = /(["'])(Motiva Sans|Twemoji Motiva Sans)\1/g;
	const rewrite = (rules, base) => {
		let out = '';
		for (const rule of rules) {
			if (rule.styleSheet) { // @import
				try { out += rewrite(rule.styleSheet.cssRules, rule.styleSheet.href || base); } catch (e) { /* another origin */ }
				continue;
			}
			if (rule.selectorText !== undefined && rule.style) {
				let body = '';
				for (const [p, v] of declarations(rule.style.cssText)) {
					let n = p === 'font-family' || p === 'font' ? v.replace(SANS, '-apple-system, system-ui, $&') : recolor(web && p.startsWith('background') ? absolute(v, base).replace(BACKDROP, 'none') : v, kindOf(p));
					if (n !== v) body += `${p}:${absolute(n, base)};`;
				}
				const inner = rule.cssRules && rule.cssRules.length ? rewrite(rule.cssRules, base) : '';
				if (body || inner) out += `${rule.selectorText}{${body}${inner}}\n`;
			} else if (typeof CSSKeyframesRule !== 'undefined' && String(rule.constructor && rule.constructor.name) === 'CSSKeyframesRule') {
				const n = recolor(rule.cssText, 'surface');
				if (n !== rule.cssText) out += absolute(n, base) + '\n';
			} else if (rule.cssRules) { // @media, @supports, @layer, @container ...
				const inner = rewrite(rule.cssRules, base);
				if (inner) out += `${rule.cssText.slice(0, rule.cssText.indexOf('{'))}{${inner}}\n`;
			}
		}
		return out;
	};

	/* --- Sheets --------------------------------------------------------------------- */
	const done = new WeakSet();
	const blocked = window.__riceBlocked = [];
	const waiting = window.__riceSheet = {};
	const place = (node, css) => {
		if (!css || !node.isConnected) return;
		const st = document.createElement('style');
		st.dataset.rice = '';
		st.textContent = css;
		node.after(st);
		allowed(st);
	};
	// the same sheet once more, with CORS: Steam's servers allow that for its own sites
	const readable = key => new Promise((yes, no) => {
		const l = document.createElement('link');
		Object.assign(l, { rel: 'stylesheet', crossOrigin: 'anonymous', media: 'not all', href: key });
		l.dataset.rice = '';
		l.onerror = () => { l.remove(); no(new Error('no CORS')); };
		l.onload = () => { try { yes(rewrite(l.sheet.cssRules, key)); } catch (e) { no(e); } l.remove(); };
		(document.head || root).append(l);
	});
	const ours = node => node.dataset.rice !== undefined || node.id === 'millennium-injected' || node.id === 'RootColors' || /\/themes\//.test(node.href || '');
	const handle = async node => {
		if (done.has(node) || ours(node)) return;
		if (node.tagName === 'STYLE') { done.add(node); if (node.sheet) place(node, rewrite(node.sheet.cssRules, '')); return; }
		if (!/\bstylesheet\b/i.test(node.rel) || !node.href) return;
		done.add(node);
		const key = node.href;
		if (shared.css[key] !== undefined) { place(node, shared.css[key]); return; }
		if (!node.sheet) await new Promise(r => { node.addEventListener('load', r, { once: true }); node.addEventListener('error', r, { once: true }); });
		let css = null;
		try { css = rewrite(node.sheet.cssRules, key); } catch (e) {
			// a page of another host: ask for it in a readable way, then for the file itself
			try {
				css = await readable(key);
			} catch (e1) { try {
				const res = await fetch(key, { credentials: 'omit' });
				const sheet = new CSSStyleSheet();
				sheet.replaceSync((await res.text()).replace(/@import[^;]+;/g, ''));
				css = rewrite(sheet.cssRules, key);
			} catch (e2) {
				// main.js reads __riceBlocked and calls this with the text; until then the page is painted
				blocked.push(key);
				waiting[key] = text => {
					delete waiting[key];
					const sheet = new CSSStyleSheet();
					sheet.replaceSync(text.replace(/@import[^;]+;/g, ''));
					place(node, rewrite(sheet.cssRules, key));
				};
			} }
		}
		if (css === null) { paintSoon(); return; }
		shared.css[key] = css;
		place(node, css);
	};

	/* --- Fallback for sheets that cannot be read: paint what is on the page --------------- */
	let painting = 0;
	const painted = new WeakSet();
	const PROPS = [['background-color', 'surface'], ['color', 'text'], ['border-top-color', 'line'], ['border-bottom-color', 'line'], ['background-image', 'surface']];
	const paint = () => {
		painting = 0;
		for (const el of document.body ? document.body.querySelectorAll('*') : []) {
			if (painted.has(el) || /^(IMG|VIDEO|SCRIPT|STYLE|CANVAS|IFRAME)$/.test(el.tagName)) continue;
			painted.add(el);
			const cs = getComputedStyle(el);
			for (const [p, kind] of PROPS) {
				const v = cs.getPropertyValue(p);
				if (!v || v === 'none' || (p === 'background-image' && v.includes('url('))) continue;
				if (p.startsWith('border') && parseFloat(cs.getPropertyValue(p.replace('color', 'width'))) === 0) continue;
				const n = recolor(v, kind);
				if (n !== v) el.style.setProperty(p, n, 'important');
			}
		}
	};
	const paintSoon = () => { if (!painting) painting = setTimeout(paint, 120); };

	const scan = () => document.querySelectorAll('link[rel~="stylesheet" i], style').forEach(n => { handle(n); });
	new MutationObserver(list => {
		for (const m of list) for (const n of m.addedNodes) {
			if (n.nodeType !== 1) continue;
			if (n.tagName === 'LINK' || n.tagName === 'STYLE') handle(n);
			else if (blocked.length) { paintSoon(); break; }
		}
	}).observe(document, { childList: true, subtree: true });
	scan();
})();
