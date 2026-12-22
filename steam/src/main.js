/*
 * The main window: tabs, search, game list, library home and status line. Everything opens Steam's own
 * pages through its router and steam:// links; games, friends and downloads come from Steam's own stores.
 * No requests of its own; ProtonDB ratings come from the rice-protondb plugin, one request per game a day.
 */
(() => {
	const W = window.opener;
	if (!W || !W.SteamUIStore || !W.SteamClient) return;
	if (window.__riceMain) window.__riceMain();
	const cleanup = [];
	window.__riceMain = () => cleanup.splice(0).forEach(fn => { try { fn(); } catch (e) { /* ignore */ } });

	const root = document.documentElement;
	const shared = W.__rice = W.__rice || { css: {}, bg: null };
	const attempt = (fn, or) => { try { const v = fn(); return v === undefined || v === null ? or : v; } catch (e) { return or; } };
	const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
	const make = (id, tag = 'div', html = '') => {
		const e = document.createElement(tag);
		e.id = 'rs-' + id;
		e.innerHTML = html;
		cleanup.push(() => e.remove());
		return e;
	};

	/* --- Steam ------------------------------------------------------------------------ */
	const history = () => W.SteamUIStore.WindowStore.MainWindowInstance.m_history;
	const route = () => attempt(() => history().location.pathname, '');
	const go = path => attempt(() => W.SteamUIStore.Navigate(path));
	const url = u => attempt(() => W.SteamClient.URL.ExecuteSteamURL(u));
	const pageUrl = () => attempt(() => W.MainWindowBrowserManager.m_URL, '');
	const callCore = (m, args) => W.Millennium.callServerMethod('core', m, args).then(r => (typeof r === 'string' ? JSON.parse(r) : r));

	const TYPES = new Set([1, 2, 8, 65536, 1073741824]); // games, software, demos, betas, non-Steam; no tools and servers (4), as in Steam
	const games = () => attempt(() => W.appStore.allApps.filter(a => a.visible_in_game_list !== false && TYPES.has(a.app_type)), []);
	const app = id => attempt(() => W.appStore.GetAppOverviewByAppID(Number(id)), null);
	const play = a => url('steam://rungameid/' + (a.m_gameid || a.gameid || a.appid));
	const played = m => (m ? hours(m) : '');
	const hours = m => (m ? (m / 60).toFixed(1) : '0.0') + 'h';
	const bytes = n => (n >= 1e9 ? (n / 1e9).toFixed(1) + ' GB' : n >= 1e6 ? Math.round(n / 1e6) + ' MB' : Math.round(n / 1e3) + ' KB');
	const ago = t => {
		if (!t) return 'never';
		const d = new Date(t * 1000);
		const n = new Date();
		const days = Math.round((new Date(n.getFullYear(), n.getMonth(), n.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 864e5);
		const some = (k, w) => `${k} ${w}${k === 1 ? '' : 's'}`;
		return days <= 0 ? 'today' : days === 1 ? 'yesterday' : days < 7 ? some(days, 'day') : days < 31 ? some(Math.round(days / 7), 'week') : days < 365 ? some(Math.round(days / 30.4), 'month') : some(Math.round(days / 365), 'year');
	};

	/* Art: the user's own, Steam's cache, then the CDN. The rest of the list waits in data-next. */
	const list = (fn, a) => attempt(() => [].concat(W.appStore[fn](a)).filter(Boolean), []);
	const img = (urls, cls = '') => {
		const u = [...new Set(urls.map(x => (x.startsWith('/') ? 'https://steamloopback.host' + x : x)))];
		return `<img alt="" loading="lazy" class="${cls}${u.length ? '' : ' gone'}" src="${esc(u[0] || 'data:,')}" data-next="${esc(u.slice(1).join(' '))}">`;
	};
	const file = (a, f) => (a.app_type === 1073741824 ? [] : [`/assets/${a.appid}/${f}`, `https://shared.steamstatic.com/store_item_assets/steam/apps/${a.appid}/${f}`]);
	const art = {
		icon: a => img([...list('GetCachedIconURLsForApp', a), ...list('GetIconURLForApp', a)], 'rs-ico'),
		hero: a => img([...list('GetCustomHeroImageURLs', a), ...file(a, 'library_hero.jpg'), ...file(a, 'header.jpg')]),
		cap: a => img([...list('GetCustomVerticalCapsuleURLs', a), ...list('GetCachedVerticalCapsuleURL', a), ...list('GetVerticalCapsuleURLForApp', a), ...file(a, 'library_600x900.jpg')]),
	};
	const onArtError = e => {
		const i = e.target;
		if (i.tagName !== 'IMG' || i.dataset.next === undefined) return;
		const [next, ...rest] = i.dataset.next.split(' ').filter(Boolean);
		i.dataset.next = rest.join(' ');
		if (next) i.src = next; else i.classList.add('gone');
	};

	/* Steam's own right-click menu of a game, found through Millennium. */
	const gameMenu = (e, id) => attempt(() => {
		const A = W.MILLENNIUM_API || window.MILLENNIUM_API;
		const Menu = A.findModuleExport((v, k) => k === '__millennium_internal_LibraryContextMenu' && typeof v === 'function');
		const maps = A.classMapList || [];
		const cls = [(maps.find(m => m.contextMenu && m.ContextMenuMouseOverlay) || {}).contextMenu, (maps.find(m => m.LibraryContextMenu) || {}).LibraryContextMenu].filter(Boolean).join(' ');
		if (!Menu || !app(id)) return;
		A.showContextMenu(W.SP_REACT.createElement(Menu, { overview: app(id), client: 'mostavailable', launchSource: 600, bInGamepadUI: false, ownerWindow: window }), e, { bFitToWindow: true, strClassName: cls });
	});

	/* One listener for everything of ours: data-do says what a click does. */
	const ACT = {
		go: v => go(v), url: v => url(v), app: v => go('/library/app/' + v), play: v => play(app(v)),
		chat: v => attempt(() => W.g_FriendsUIApp.m_FriendStore.GetFriend(Number(v)).OpenChatDialog()),
		friends: () => url('steam://open/friends'),
		back: () => attempt(() => history().goBack()), forward: () => attempt(() => history().goForward()),
		fold: v => { folded[v] = !folded[v]; attempt(() => localStorage.setItem('rice-folded', JSON.stringify(folded))); update(); },
		bg: () => setBg(root.dataset.rsBg === 'gray' ? 'black' : 'gray'),
	};
	const wire = e => {
		e.addEventListener('click', ev => {
			const t = ev.target.closest('[data-do]');
			if (!t) return;
			const [act, ...v] = t.dataset.do.split(' ');
			ACT[act](v.join(' '));
			setTimeout(update, 60);
		});
		e.addEventListener('contextmenu', ev => {
			const t = ev.target.closest('[data-do^="app "], [data-do^="play "]');
			ev.preventDefault();
			if (t) gameMenu(ev, t.dataset.do.split(' ')[1]);
		});
		e.addEventListener('error', onArtError, true);
		return e;
	};

	/* --- Background switch -------------------------------------------------------------- */
	let themeName = '';
	const setBg = v => {
		shared.bg = v;
		W.dispatchEvent(new W.Event('rice-bg'));
		callCore('Core_ChangeCondition', [themeName, v, 'Background']).catch(() => { /* stays until Steam restarts */ });
		web.background();
	};

	/* --- Store and community pages ------------------------------------------------------------
	 * On macOS Millennium 3.8.0 does not add a theme's files to web pages (its issue #1049). Its interface
	 * for plugins does reach them, so this sends recolor.js and the styles there: once for the open
	 * document, and registered for every later one. Called in the name of the rice-protondb plugin.
	 */
	const web = (() => {
		const open = shared.web = shared.web || {}; // page id -> { session, script }
		const SITE = /^https:\/\/(store\.steampowered|steamcommunity|help\.steampowered)\.com\//;
		// Packed by build.py: Millennium rewrites class names inside a theme's strings, and code in a string with them.
		const unpack = s => new TextDecoder().decode(Uint8Array.from(atob(s), c => c.charCodeAt(0)));
		const source = () => `window.__riceWeb=${JSON.stringify({ bg: root.dataset.rsBg || 'black', css: unpack('@file base.css') + unpack('@file web.css') })};\n` + unpack('@file recolor.js');
		let api = null;
		let busy = false;
		let failed = 0; // rounds in a row
		let problem = '';
		const within = (promise, ms, what) => Promise.race([promise, new Promise((r, no) => setTimeout(() => no(new Error(what + ': no answer')), ms))]);
		// a plugin's own way in first, then the one Millennium's settings use
		const connect = async () => {
			const M = W.MILLENNIUM_API;
			if (!M) throw new Error('Millennium has no plugin interface');
			let last = new Error('no browser protocol in Millennium');
			for (const make of [() => M.MillenniumChromeDevToolsProtocol && new M.MillenniumChromeDevToolsProtocol('rice-protondb'), () => M.ChromeDevToolsProtocol]) {
				try {
					const a = make();
					if (a) { await within(a.send('Target.getTargets'), 4000, 'Target.getTargets'); return a; }
				} catch (e) { last = e; }
			}
			throw last;
		};
		const send = async (method, params, session) => {
			api = api || await connect();
			return within(api.send(method, params, session), 5000, method);
		};
		const run = async (page, expression) => {
			const r = await send('Runtime.evaluate', { expression, returnByValue: true }, page.session);
			const x = r.exceptionDetails;
			if (x) throw new Error('in the page: ' + String((x.exception && x.exception.description) || x.text).split('\n').slice(0, 2).join(' '));
			return r.result && r.result.value;
		};
		const register = async page => {
			if (page.script) await send('Page.removeScriptToEvaluateOnNewDocument', { identifier: page.script }, page.session);
			page.script = (await send('Page.addScriptToEvaluateOnNewDocument', { source: source() }, page.session)).identifier;
		};
		// style sheets the page itself may not read: get their text from the browser
		const sheets = async page => {
			const urls = Object.values(await run(page, 'Object.keys(window.__riceSheet||{})') || {});
			if (!urls.length) return;
			const frame = (await send('Page.getFrameTree', {}, page.session)).frameTree.frame.id;
			for (const u of urls) {
				const c = await send('Page.getResourceContent', { frameId: frame, url: u }, page.session).catch(() => null);
				const text = c ? (c.base64Encoded ? atob(c.content) : c.content) : '';
				await run(page, `window.__riceSheet[${JSON.stringify(u)}]&&window.__riceSheet[${JSON.stringify(u)}](${JSON.stringify(text)})`);
			}
		};
		// ~/.local/state/monochrome-macos-rice/logs/steam-theme.log, by way of the plugin; only what changed
		const said = {};
		const say = (what, text) => {
			if (said[what] === text) return;
			said[what] = text;
			attempt(() => W.Millennium.callServerMethod('rice-protondb', 'report', [`${what} ${text}`]).catch(() => { /* no log */ }));
		};
		// host and first part of the path: enough to know the page, nothing of what was searched
		const short = u => attempt(() => { const x = new URL(u); return x.host + '/' + x.pathname.split('/')[1]; }, 'other');
		const visit = async () => {
			if (busy) return;
			busy = true;
			let error = '';
			let styled = 0;
			try {
				const { targetInfos } = await send('Target.getTargets');
				say('targets', targetInfos.map(t => `${t.type}:${/^https:/.test(t.url) ? short(t.url) : t.url.split(':')[0]}`).sort().join(' '));
				for (const id of Object.keys(open)) if (!targetInfos.some(t => t.targetId === id)) delete open[id];
				for (const t of targetInfos) {
					if (/worker|iframe/.test(t.type) || !SITE.test(t.url)) continue;
					const name = `page ${t.targetId.slice(0, 6)} ${short(t.url)}`;
					let step = 'attach';
					try {
						if (!open[t.targetId]) {
							const page = { session: (await send('Target.attachToTarget', { targetId: t.targetId, flatten: true })).sessionId };
							step = 'enable';
							await send('Page.enable', {}, page.session);
							step = 'register';
							await register(page);
							open[t.targetId] = page;
						}
						step = 'run';
						await run(open[t.targetId], `window.__riceRecolor||(()=>{${source()}})();0`);
						step = 'sheets';
						await sheets(open[t.targetId]);
						step = 'look';
						const look = await run(open[t.targetId], 'window.__riceLook?window.__riceLook():null');
						say(name, JSON.stringify(look));
						if (!look || look.styled) styled++; // null: a sign-in page, left alone
						else error = `styles are refused by the page (${look.rice} sent)`;
					} catch (e) {
						error = `${step}: ${e.message}`;
						say(name, error);
						delete open[t.targetId]; // the page went away: next round attaches again
						console.warn('[rice] store page:', error);
					}
				}
				if (!styled && !error) error = `page not found among ${targetInfos.length}`;
			} catch (e) {
				error = e.message;
				say('targets', error);
				api = null;
				console.warn('[rice] store pages are out of reach:', e.message);
			}
			failed = error ? failed + 1 : 0;
			problem = failed > 2 ? error : ''; // a page that is only just opening is no problem
			busy = false;
		};
		const background = () => {
			for (const page of Object.values(open)) {
				register(page).catch(() => { /* gone */ });
				run(page, `document.documentElement.dataset.rsBg=${JSON.stringify(root.dataset.rsBg)}`).catch(() => { /* gone */ });
			}
		};
		return { visit, background, say, problem: () => problem };
	})();

	/* --- Tabs and search ------------------------------------------------------------------ */
	const TABS = [['library', 'go /library/home'], ['store', 'url steam://store'], ['community', 'url steam://url/CommunityHome']];
	const top = wire(make('top', 'header', `<nav aria-label="Main">${TABS.map(([n, d]) => `<button type="button" data-tab="${n}" data-do="${d}">${n}</button>`).join('')}</nav>`
		+ '<div class="hist"><button type="button" data-do="back" aria-label="Back">‹</button><button type="button" data-do="forward" aria-label="Forward">›</button></div>'
		+ '<div id="rs-search"><label><i>&gt;</i><input type="text" spellcheck="false" autocomplete="off" aria-label="Search library and store" placeholder="Search library and store"><i>⌘K</i></label><div id="rs-pop" hidden></div></div>'));
	const field = top.querySelector('input');
	const pop = top.querySelector('#rs-pop');
	let hits = [];
	let at = 0;
	// The store page is a native view above this window: while results are open it is moved out of the way.
	let parked = false;
	const view = () => attempt(() => W.MainWindowBrowserManager.m_browser, null);
	const park = on => {
		if (on === parked || !view()) return;
		if (on && !route().startsWith('/browser')) return;
		parked = on;
		attempt(() => {
			if (on) { view().SetBounds(0, 0, 1, 1); view().SetVisible(false); return; }
			const r = document.querySelector('.Browser') && document.querySelector('.Browser').getBoundingClientRect();
			if (r && r.width) view().SetBounds(r.left, r.top, r.width, r.height);
			if (route().startsWith('/browser')) view().SetVisible(true);
		});
	};
	const closeSearch = () => { pop.hidden = true; park(false); };
	const search = () => {
		const q = field.value.trim();
		if (!q) { closeSearch(); return; }
		const l = q.toLowerCase();
		hits = games().filter(a => (a.display_name || '').toLowerCase().includes(l))
			.sort((a, b) => (b.rt_last_time_played || 0) - (a.rt_last_time_played || 0)).slice(0, 7)
			.map(a => [`app ${a.appid}`, art.icon(a), a.display_name, hours(a.minutes_playtime_forever)]);
		hits.push([`url steam://openurl/https://store.steampowered.com/search/?term=${encodeURIComponent(q)}`, '', `Search the store for “${q}”`, 'store']);
		at = Math.min(at, hits.length - 1);
		pop.innerHTML = hits.map(([d, i, n, x], k) => `<button type="button" class="${k === at ? 'on' : ''}" data-do="${esc(d)}">${i}<span class="rs-ell">${esc(n)}</span><span class="rs-num">${esc(x)}</span></button>`).join('');
		pop.hidden = false;
		park(true);
	};
	const pick = () => { const b = pop.children[at]; field.value = ''; field.blur(); closeSearch(); if (b) b.click(); };
	field.addEventListener('input', () => { at = 0; search(); });
	field.addEventListener('focus', search);
	field.addEventListener('blur', () => setTimeout(closeSearch, 150));
	field.addEventListener('keydown', e => {
		if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { at = (at + (e.key === 'ArrowDown' ? 1 : hits.length - 1)) % Math.max(1, hits.length); search(); }
		else if (e.key === 'Enter') { if (!pop.hidden) pick(); }
		else if (e.key === 'Escape') { field.value = ''; field.blur(); }
		else return;
		e.preventDefault();
	});
	pop.addEventListener('mousedown', e => e.preventDefault());
	pop.addEventListener('click', () => { field.value = ''; field.blur(); });
	const onKey = e => { if ((e.metaKey || e.ctrlKey) && !e.shiftKey && !e.altKey && e.key.toLowerCase() === 'k') { field.focus(); field.select(); e.preventDefault(); } };
	window.addEventListener('keydown', onKey, true);
	cleanup.push(() => { window.removeEventListener('keydown', onKey, true); park(false); });

	/* --- Blocks ------------------------------------------------------------------------------ */
	// innerHTML only when the data changed, so scrolling and hovering are not disturbed
	const fill = (e, key, html) => { if (e.__key !== key) { e.__key = key; e.innerHTML = html(); } };

	let folded = attempt(() => JSON.parse(localStorage.getItem('rice-folded')), {});
	const games2 = wire(make('list', 'section', '<h2></h2><label>/<input type="text" spellcheck="false" autocomplete="off" aria-label="Filter games" placeholder="filter"></label><div class="rows"></div>'));
	games2.className = 'rs-box';
	const filter = games2.querySelector('input');
	filter.addEventListener('input', () => update());
	filter.addEventListener('keydown', e => { if (e.key === 'Escape') { filter.value = ''; update(); } });
	const drawList = current => {
		const all = games();
		const q = filter.value.trim().toLowerCase();
		const shown = all.filter(a => !q || (a.display_name || '').toLowerCase().includes(q)).sort((a, b) => (a.sort_as || a.display_name || '').localeCompare(b.sort_as || b.display_name || ''));
		fill(games2.querySelector('h2'), String(all.length), () => `games <small>${all.length}</small>`);
		const rows = games2.querySelector('.rows');
		fill(rows, JSON.stringify([q, folded]) + shown.map(a => [a.appid, a.display_name, a.minutes_playtime_forever, a.installed ? 1 : 0].join()).join(), () => [['installed', true], ['not installed', false]].map(([name, on]) => {
			const l = shown.filter(a => !!a.installed === on);
			const shut = folded[name] && !q;
			return l.length ? `<button type="button" class="grp" data-do="fold ${name}" aria-expanded="${!shut}"><span>${shut ? '+ ' : ''}${name}</span><span>${l.length}</span></button>`
				+ (shut ? '' : l.map(a => `<button type="button" class="row${on ? '' : ' off'}" data-do="app ${a.appid}" title="${esc(a.display_name)}">${art.icon(a)}<span class="rs-ell">${esc(a.display_name)}</span><span class="rs-num">${played(a.minutes_playtime_forever)}</span></button>`).join('')) : '';
		}).join(''));
		for (const r of rows.querySelectorAll('.row')) {
			const is = r.dataset.do === 'app ' + current;
			if (is !== r.hasAttribute('aria-current')) r.toggleAttribute('aria-current', is);
		}
	};

	const friends = () => attempt(() => W.g_FriendsUIApp.m_FriendStore.all_friends.map(f => {
		const p = f.persona || {};
		const st = !p.m_ePersonaState ? 'offline' : p.m_unGamePlayedAppID || (p.m_gameid && p.m_gameid !== '0') ? 'ingame' : 'online';
		const hash = p.m_strAvatarHash;
		return {
			id: f.accountid, st, name: f.display_name || p.m_strPlayerName || '',
			text: st === 'ingame' ? 'in ' + attempt(() => f.current_game_name || 'a game', 'a game') : attempt(() => f.localized_online_status, st),
			pic: `https://avatars.steamstatic.com/${hash && !/^0+$/.test(hash) ? hash : 'fef49e7fa7e1997310d705b2a6158ff8dc1cdfeb'}_medium.jpg`,
		};
	}).filter(f => f.st !== 'offline').sort((a, b) => (a.st === b.st ? a.name.localeCompare(b.name) : a.st === 'ingame' ? -1 : 1)), []);

	const home = wire(make('home', 'main'));
	const drawHome = () => {
		const recent = games().filter(a => a.rt_last_time_played).sort((a, b) => b.rt_last_time_played - a.rt_last_time_played).slice(0, 13);
		const a = recent[0];
		const fr = friends();
		const ach = a && attempt(() => { const p = W.appAchievementProgressCache.m_achievementProgress.mapCache.get(a.appid); return p && p.total ? p : null; }, null);
		fill(home, JSON.stringify([recent.map(g => [g.appid, g.installed, g.minutes_playtime_forever, ago(g.rt_last_time_played)]), fr, ach && ach.unlocked]), () => {
			const cont = a ? `<section class="rs-box live cont"><h2>continue</h2><button type="button" class="hero" data-do="app ${a.appid}" aria-label="${esc(a.display_name)}">${art.hero(a)}</button>
				<div class="info"><h1>${esc(a.display_name)}</h1><dl><dt>played</dt><dd>${hours(a.minutes_playtime_forever)}</dd><dt>last</dt><dd>${ago(a.rt_last_time_played)}</dd>${a.installed && Number(a.size_on_disk) ? `<dt>size</dt><dd>${bytes(Number(a.size_on_disk))}</dd>` : ''}${ach ? `<dt>done</dt><dd>${ach.unlocked}/${ach.total}</dd>` : ''}</dl>
				${ach ? `<div class="rs-bar" style="--p:${(ach.unlocked / ach.total * 100).toFixed(1)}%"></div>` : ''}
				<div class="acts"><button type="button" class="go" data-do="${a.installed ? 'play' : 'app'} ${a.appid}">${a.installed ? 'Play' : 'Open'}</button><button type="button" data-do="app ${a.appid}">Details</button></div></div></section>` : '';
			return `<div class="in"><div class="duo">${cont}<section class="rs-box friends"><h2>friends <small>${fr.length}</small></h2>${fr.length ? fr.slice(0, 6).map(f => `<button type="button" data-do="chat ${f.id}"><img alt="" src="${esc(f.pic)}"><span class="rs-ell">${esc(f.name)}<small class="${f.st} rs-ell">${esc(f.text)}</small></span></button>`).join('') : '<p>Nobody is online</p>'}</section></div>
				<section class="rs-box recent"><h2>recent</h2><div class="caps">${recent.slice(1).map(g => `<button type="button" class="cap" data-do="app ${g.appid}" title="${esc(g.display_name)}"><span class="art">${art.cap(g)}<b>${esc(g.display_name)}</b></span><span class="meta rs-num"><span>${ago(g.rt_last_time_played)}</span><span>${hours(g.minutes_playtime_forever)}</span></span></button>`).join('')}</div></section></div>`;
		});
	};

	const foot = wire(make('foot', 'footer', '<button type="button" class="dl" data-do="go /library/downloads"></button><button type="button" class="push" data-do="friends"></button><span class="bad"></span><button type="button" class="bg" data-do="bg" title="Switch the background"></button>'));
	const drawFoot = () => {
		const [dl, fr, bad, bg] = foot.children;
		const o = attempt(() => W.downloadsStore.m_DownloadOverview.get('0'), null) || {};
		const total = Number(o.update_bytes_to_download) || 0;
		const p = total ? Math.min(100, Number(o.update_bytes_downloaded || 0) / total * 100) : 0;
		const name = o.update_appid && app(o.update_appid) ? app(o.update_appid).display_name : '';
		const left = Number(o.update_seconds_remaining) || 0;
		const rate = Number(o.update_network_bytes_per_second) || 0;
		fill(dl, [name, p.toFixed(0), rate, left].join(), () => (name
			? `<b>↓ ${esc(name)} ${p.toFixed(0)}%</b><span class="rs-bar" style="--p:${p.toFixed(1)}%"></span>${rate ? `<span>${(rate / 1e6).toFixed(1)} MB/s</span>` : '<span>paused</span>'}${left > 0 && rate ? `<span>${left < 60 ? left + ' s' : left < 5400 ? Math.round(left / 60) + ' min' : (left / 3600).toFixed(1) + ' h'} left</span>` : ''}`
			: '↓ downloads'));
		const n = friends().length;
		const trouble = route().startsWith('/browser') ? web.problem() : '';
		fill(bad, trouble, () => (trouble ? 'store styles: ' + esc(trouble) : ''));
		fill(fr, String(n), () => `${n} friend${n === 1 ? '' : 's'} online`);
		const v = root.dataset.rsBg === 'gray' ? 'gray' : 'black';
		fill(bg, v, () => 'bg: ' + v);
	};

	/* ProtonDB: how the game runs with Proton on Linux. A hint for NotProton on the Mac, not a promise. */
	const TIERS = ['platinum', 'gold', 'silver', 'bronze', 'borked', 'native', 'pending'];
	const ratings = shared.ratings = shared.ratings || {};
	const drawProton = a => {
		const id = a && a.app_type !== 1073741824 ? a.appid : 0;
		let r = id && ratings[id];
		if (id && !r) {
			r = ratings[id] = { wait: true };
			Promise.resolve().then(() => W.Millennium.callServerMethod('rice-protondb', 'get_rating', [String(id)]))
				.then(v => { ratings[id] = (typeof v === 'string' ? JSON.parse(v) : v) || { off: true }; }, () => { ratings[id] = { off: true }; })
				.then(() => {
					if (ratings[id].error || ratings[id].off) setTimeout(() => { delete ratings[id]; }, 3e5);
					update();
				});
		}
		const known = r && (r.tier === 'none' || TIERS.includes(r.tier));
		if (proton.hidden === !!known) proton.hidden = !known;
		if (!known) return;
		proton.dataset.do = 'url steam://openurl_external/https://www.protondb.com/app/' + id;
		const score = Number(r.score) > 0 ? ` ${Math.round(r.score * 100)}%` : '';
		fill(proton, id + r.tier + score, () => `<span>protondb</span> ${r.tier === 'none' ? '<span>no reports</span>' : `<b class="${r.tier}">${r.tier}${score}</b>`}`);
		proton.title = ['How it runs with Proton on Linux', r.total ? `${r.total} reports` : '', TIERS.includes(r.trend) ? 'lately ' + r.trend : '', r.confidence ? 'confidence: ' + r.confidence : ''].filter(Boolean).join(' · ');
	};

	/* --- Keep in step with Steam --------------------------------------------------------------- */
	const frame = wire(make('frame', 'div', '<h2></h2><button type="button" hidden></button>'));
	const proton = frame.lastChild;
	frame.className = 'rs-box live';
	let own = true;
	const PANEL = '.$(MainPanel@LibraryWindowDivider)';
	const put = (e, on) => { if (on && !e.isConnected) document.body.append(e); if (e.hidden === on) e.hidden = !on; };
	function update() {
		const bar = document.querySelector('.$(TopBar@FocusNavigationRoot)');
		if (!bar) { root.classList.remove('rs-on', 'rs-own'); [top, games2, home, foot, frame].forEach(e => e.remove()); return; }
		const r = route();
		const panel = document.querySelector(PANEL);
		root.classList.add('rs-on');
		root.classList.toggle('rs-own', own);

		const light = bar.querySelector('.windowControlButton');
		if (light && light.parentElement.dataset.rsLights === undefined) light.parentElement.dataset.rsLights = '';
		const ctl = bar.querySelector('.$(TitleBarControls@FocusNavigationRoot)');
		const cr = ctl && ctl.getBoundingClientRect();
		root.style.setProperty('--rs-ctl', (cr && cr.width ? Math.round(innerWidth - cr.left + 16) : 16) + 'px');

		put(top, true);
		put(foot, true);
		const tab = r.startsWith('/library') ? 'library' : r.startsWith('/browser') ? (/^https:\/\/(steamcommunity|help\.steampowered)\.com/.test(pageUrl()) ? 'community' : 'store') : '';
		for (const b of top.querySelectorAll('[data-tab]')) b.toggleAttribute('aria-current', b.dataset.tab === tab);

		const lib = tab === 'library' && !!panel;
		const atHome = lib && /^\/library(\/home)?\/?$/.test(r);
		const id = (r.match(/^\/library\/app\/(\d+)/) || [])[1];
		put(games2, lib && own);
		if (lib && own) drawList(id);
		const box = lib && panel.getBoundingClientRect();
		put(home, atHome);
		if (atHome) { if (!own) root.style.setProperty('--rs-home-left', Math.round(box.left - 16) + 'px'); drawHome(); }
		put(frame, lib && !atHome);
		if (lib && !atHome) {
			const a = id && app(id);
			fill(frame.firstChild, r, () => esc(a ? a.display_name : r.split('/')[2] || 'library'));
			drawProton(a);
			Object.assign(frame.style, { left: box.left + 'px', top: box.top + 'px', width: box.width + 'px', height: box.height + 'px' });
		}
		drawFoot();
		if (tab === 'store' || tab === 'community') web.visit();
	}

	const start = async () => {
		update();
		const timer = setInterval(update, 1000);
		window.addEventListener('resize', update);
		W.addEventListener('rice-bg', update);
		const stop = attempt(() => history().listen(() => setTimeout(update, 0)), null);
		cleanup.push(() => {
			clearInterval(timer);
			window.removeEventListener('resize', update);
			W.removeEventListener('rice-bg', update);
			if (typeof stop === 'function') stop();
			root.classList.remove('rs-on', 'rs-own');
		});
		try {
			const t = (await callCore('Core_GetBackendConfig', [])).themes || {};
			themeName = t.activeTheme || '';
			web.say('start', `theme ${themeName} @version`);
			own = ((t.conditions || {})[themeName] || {})['Game list'] !== 'Steam';
			update();
		} catch (e) { /* defaults */ }
	};
	start();
})();
