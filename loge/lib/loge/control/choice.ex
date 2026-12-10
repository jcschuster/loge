defmodule Loge.Control.Choice do
  @moduledoc """
  A choice of a control with what a consumer shows beside it. `value` is what
  `Loge.Control.cast/2` reads and `c:Loge.Engine.run/2` gets. `kinds` say what the
  choice is, from the few its control's choices share, such as `"prover"` and
  `"model finder"`; a consumer marks each kind and gives the marks a legend. `tags`
  tell it from choices of the same kind, such as the dialects a prover reads.
  """

  @enforce_keys [:value]
  defstruct [:value, kinds: [], tags: []]

  @typedoc "A control's choice with its kinds and tags."
  @type t :: %__MODULE__{value: term(), kinds: [String.t()], tags: [String.t()]}
end
