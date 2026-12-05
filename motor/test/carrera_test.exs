defmodule Cotizador.CarreraTest do
  use ExUnit.Case, async: true

  test "dos incrementos concurrentes pierden una actualizacion si comparten estado sin sincronizar" do
    prueba = self()
    contador = Cotizador.Contador.nuevo()

    barrera = fn ->
      send(prueba, {:leyo, self()})

      receive do
        :continuar -> :ok
      after
        1_000 -> raise "tiempo agotado esperando liberacion"
      end
    end

    t1 = Task.async(fn -> Cotizador.Contador.incrementar(contador, barrera) end)
    t2 = Task.async(fn -> Cotizador.Contador.incrementar(contador, barrera) end)

    assert_receive {:leyo, pid1}, 1_000
    assert_receive {:leyo, pid2}, 1_000

    send(pid1, :continuar)
    send(pid2, :continuar)

    assert :ok == Task.await(t1, 1_000)
    assert :ok == Task.await(t2, 1_000)
    assert Cotizador.Contador.total(contador) == 2
  end
end
