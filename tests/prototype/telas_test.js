/* Roda dentro da página, depois do script do protótipo. O relógio é de mentira: step() dispara o próximo timer. */
(() => {
	const queue = new Map();
	let last = 0, total = 0;
	const failures = [];
	window.setTimeout = fn => { queue.set(++last, fn); return last; };
	window.clearTimeout = id => queue.delete(id);
	const step = () => { const [id, fn] = queue.entries().next().value; queue.delete(id); fn(); };
	const until = id => { for (let i = 0; i < 30 && S.id !== id; i++) step(); };
	const check = (name, ok) => { total++; if (!ok) failures.push("falhou: " + name); };
	const el = sel => stage.querySelector(sel);
	const has = key => stage.textContent.includes(TEXT[key][S.lang]);
	const focused = () => document.activeElement.dataset.id;
	const press = key => document.activeElement.dispatchEvent(new KeyboardEvent("keydown", {key, bubbles:true, cancelable:true}));
	const type = (sel, value) => { el(sel).value = value; el(sel).dispatchEvent(new Event("input", {bubbles:true})); };
	const hostRoom = players => { go("t02-criar"); act("players:" + players); act("create"); until("t02-lobby-pronto"); };

	try {
		for (const players of [2, 3, 4]) {
			hostRoom(players);
			check(players + " jogadores no lobby", stage.querySelectorAll(".card").length === players);
		}

		/* Anfitrião. */
		act("start");
		act("pause"); act("askleave");
		check("anfitrião lê o texto de anfitrião", has("leaveHost"));
		go("t03-vaga", false); act("pause"); act("askleave");
		check("estado com vaga é de anfitrião", has("leaveHost"));

		/* Convidado, inclusive depois de passar pelas opções. */
		go("t02-entrar"); type("#code", "K7M2Q"); act("join"); until("t03-seguro");
		act("pause"); act("options:pause"); act("closeoptions"); act("askleave");
		check("convidado lê o texto de convidado na pausa", has("leaveGuest"));
		act("pause"); act("resume"); until("t04-vitoria");
		check("convidado não aparece como anfitrião no fim", !el(".card").textContent.includes(TEXT.you[S.lang]));
		act("askleave");
		check("convidado lê o texto de convidado no fim", has("leaveGuest"));

		/* Ouro: soma uma vez por partida. */
		const before = S.saved = 1000;
		go("t01-menu");
		check("ouro do fim vai para o menu", S.saved === before + 450 && stage.textContent.includes(String(before + 450)));
		go("t02-criar"); act("create"); until("t02-lobby-pronto"); act("start"); until("t04-vitoria"); until("t03-seguro");
		go("t01-menu");
		check("segunda partida soma uma vez só", S.saved === before + 900);

		/* Foco: apelido durante a troca automática do lobby e menu de pausa durante a partida. */
		go("t02-criar"); act("create"); until("t02-lobby-sozinho");
		el("#nick").focus(); type("#nick", "Zé"); el("#nick").setSelectionRange(2, 2);
		step();
		check("apelido mantém o foco", focused() === "nick" && document.activeElement.selectionStart === 2);
		until("t02-lobby-pronto"); act("start");
		act("pause"); el('[data-id="options:pause"]').focus();
		step();
		check("pausa mantém o foco com a partida andando", S.overlay === "pause" && focused() === "options:pause");

		/* Entrar sem código. */
		go("t02-entrar"); type("#code", ""); act("join");
		check("campo vazio continua vazio", S.id === "t02-codigo-errado" && el("#code").value === "");
		go("t02-codigo-errado", false); act("join");
		check("código de exemplo do seletor é enviado", S.id === "t02-espera-entrar");

		/* Nomes de tecla seguem o idioma. */
		S.keys = DEFAULT_KEYS.slice();
		go("t05-teclas"); act("key:4"); press("ArrowUp");
		check("seta em português", el('[data-id="key:4"]').textContent === "Seta para cima");
		act("lang:1");
		check("seta em inglês", el('[data-id="key:4"]').textContent === "Up arrow");
		act("key:5"); press('"');
		check("aspas não quebram o rótulo", el('[data-id="key:5"]').getAttribute("aria-label").endsWith(': "'));

		/* Regras de texto. */
		S.lang = 0;
		go("t02-criar");
		check("botão de entrar começa com verbo", el('[data-id="go:t02-entrar"]').textContent === "Entrar com código");
		go("t02-entrar");
		check("botão de criar começa com verbo", el('[data-id="go:t02-criar"]').textContent === "Criar sala");
		check("mensagem de sala já aberta fala deste jogo", TEXT.eBusy[0].includes("neste jogo"));
	} catch (error) {
		failures.push("quebrou: " + error.message);
	}
	document.getElementById("audit").textContent = `RESULT ${failures.length} de ${total}\n${failures.join("\n")}\nEND`;
})();
