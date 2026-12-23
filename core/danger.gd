class_name Danger
extends RefCounted

## Em que ponto do perigo o templo está. Som, música e aviso na tela leem daqui,
## para mudarem juntos.

enum Level { SAFE, SLIPPING, TIPPING }

## Folga para voltar atrás: perto do limite, o aviso não pode piscar.
const SLACK: float = 1.0


static func next(now: Level, angle: float, elapsed: float, balance: Balance) -> Level:
	if angle > balance.limit_at(elapsed) - (SLACK if now == Level.TIPPING else 0.0):
		return Level.TIPPING
	if angle > balance.slip_at(elapsed) - (SLACK if now != Level.SAFE else 0.0):
		return Level.SLIPPING
	return Level.SAFE
