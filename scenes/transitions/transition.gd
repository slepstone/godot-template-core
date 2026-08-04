@abstract
class_name Transition
extends CanvasLayer

## Cover the screen before the Scene Change.
@abstract func play_out() -> void

## Reveal the screen after the Scene Change.
@abstract func play_in() -> void
