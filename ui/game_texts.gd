class_name GameTexts
extends RefCounted

## Chaves de tradução dos resultados, motivos e falhas que `Main` conhece.

const RESULTS: Dictionary[MatchRules.Result, String] = {
	MatchRules.Result.VICTORY: "END_VICTORY",
	MatchRules.Result.ESCAPE: "END_ESCAPE",
	MatchRules.Result.DEFEAT: "END_DEFEAT",
}
const REASONS: Dictionary[Session.Reason, String] = {
	Session.Reason.LEFT: "REASON_LEFT",
	Session.Reason.HOST_LEFT: "REASON_HOST_LEFT",
	Session.Reason.CONNECT_FAILED: "REASON_CONNECT_FAILED",
	Session.Reason.REFUSED: "REASON_REFUSED",
}
const FAILURES: Dictionary[EosRoom.Failure, String] = {
	EosRoom.Failure.NO_ADDON: "ERR_NO_ADDON",
	EosRoom.Failure.NO_CREDENTIALS: "ERR_NO_CREDENTIALS",
	EosRoom.Failure.NO_INTERNET: "ERR_NET",
	EosRoom.Failure.WRONG_CODE: "ERR_WRONG",
	EosRoom.Failure.ROOM_FULL: "ERR_FULL",
	EosRoom.Failure.OLD_VERSION: "ERR_VERSION",
	EosRoom.Failure.SAME_PLAYER: "ERR_SAME",
	EosRoom.Failure.BUSY: "ERR_BUSY",
	EosRoom.Failure.CANCELED: "ERR_CANCELED",
	EosRoom.Failure.SERVICE: "ERR_SERVICE",
}
