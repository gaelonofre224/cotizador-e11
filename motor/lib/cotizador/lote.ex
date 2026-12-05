defmodule Cotizador.Lote do
  def resumen(embarques, reglas) do
    coordinador = self()
    ref = make_ref()

    cantidad =
      embarques
      |> Enum.with_index()
      |> Enum.reduce(0, fn {embarque, indice}, cuenta ->
        spawn_link(fn ->
          resultado = Cotizador.cotizar(embarque, reglas)
          send(coordinador, {ref, indice, embarque.id, embarque.puente, resultado})
        end)

        cuenta + 1
      end)

    puentes_cero = Map.new(reglas.cuota_puente, fn {puente, _cuota} -> {puente, 0} end)

    inicial = %{
      cotizados: 0,
      rechazados: [],
      total: 0,
      por_puente: puentes_cero
    }

    resultado =
      recibir_todos(ref, cantidad, [])
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.reduce(inicial, &acumular/2)

    %{resultado | rechazados: Enum.reverse(resultado.rechazados)}
  end

  defp recibir_todos(_ref, 0, recibidos), do: recibidos

  defp recibir_todos(ref, pendientes, recibidos) do
    receive do
      {^ref, indice, id, puente, resultado} ->
        recibir_todos(ref, pendientes - 1, [{indice, id, puente, resultado} | recibidos])
    after
      5_000 ->
        raise "tiempo agotado esperando resultados del lote"
    end
  end

  defp acumular({_indice, _id, puente, {:ok, cotizacion}}, acc) do
    %{
      acc
      | cotizados: acc.cotizados + 1,
        total: acc.total + cotizacion.total,
        por_puente: Map.update!(acc.por_puente, puente, &(&1 + cotizacion.total))
    }
  end

  defp acumular({_indice, id, _puente, {:error, motivo}}, acc) do
    %{acc | rechazados: [{id, motivo} | acc.rechazados]}
  end
end
