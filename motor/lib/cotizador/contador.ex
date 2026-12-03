defmodule Cotizador.Contador do
  def nuevo do
    spawn(fn -> loop(0) end)
  end

  def total(contador) do
    ref = make_ref()
    send(contador, {:total, self(), ref})

    receive do
      {^ref, actual} -> actual
    after
      1_000 -> raise "tiempo agotado al consultar total"
    end
  end

  def incrementar(contador, despues_de_leer \\ fn -> :ok end) do
    despues_de_leer.()
    ref = make_ref()
    send(contador, {:incrementar, self(), ref})

    receive do
      {^ref, :ok} -> :ok
    after
      1_000 -> raise "tiempo agotado al incrementar"
    end
  end

  defp loop(actual) do
    receive do
      {:total, origen, ref} ->
        send(origen, {ref, actual})
        loop(actual)

      {:incrementar, origen, ref} ->
        send(origen, {ref, :ok})
        loop(actual + 1)
    end
  end
end
