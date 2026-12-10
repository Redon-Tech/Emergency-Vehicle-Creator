-- Redon Tech Emergency Vehicle Creator, MIT License

export type TurnSignalName = "Left" | "Right" | "Hazard"
export type HeadlightState = boolean

export type TurnSignalCallback = (state: TurnSignalName, state: boolean) -> ()
export type HeadlightCallback = (state: HeadlightState) -> ()

export type Callbacks = {
	TurnSignal: TurnSignalCallback,
	Headlight: HeadlightCallback,
}

return {}
