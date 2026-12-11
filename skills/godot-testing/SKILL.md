---
name: godot-testing
description: Cómo montar y escribir tests automatizados para un juego Godot 4 en C# (GdUnit4Net recomendado, alternativa Chickensoft GoDotTest), qué testear y cómo diseñar el código para que sea testeable. Úsala al añadir tests, cuando gf-test dice que no hay tests configurados, o al planificar la verificación de una feature.
---

# Tests en Godot 4 + C#

## 1. Qué testear (pirámide para juegos)

1. **Lógica pura en C# plano** (sin nodos): fórmulas de daño, inventario, economía, generación procedural con semilla, máquinas de estado. → Tests unitarios rápidos. **Diseña para esto**: saca la lógica de los nodos a clases normales que el nodo usa.
2. **Escenas aisladas**: cargar `Player.tscn`, simular input/frames, comprobar estado. → Tests de escena (necesitan el runtime de Godot).
3. **Flujo completo**: `gf-run` con `--input` y `--watch` sobre un nivel (smoke test / playtest automático).

Cada criterio de aceptación de una spec debe acabar en al menos uno de estos tres niveles.

## 2. Montar GdUnit4Net (recomendado)

1. Añade al `.csproj` del juego (o a un proyecto de tests aparte que lo referencie) los paquetes NuGet de GdUnit4Net — `gdUnit4.api`, `gdUnit4.test.adapter` (y opcionalmente `gdUnit4.analyzers`) — más `Microsoft.NET.Test.Sdk`. Usa `dotnet add package <nombre>` para obtener la versión estable actual en vez de escribir números de versión de memoria.
2. Crea `.runsettings` en la raíz con la variable `GODOT_BIN` (o deja que `gf-test` la exporte) y referencia el archivo en `.godot-forge/config.env` con `GF_TEST_SETTINGS=".runsettings"`.
3. Fija `GF_TEST_FRAMEWORK="gdunit4"` en `.godot-forge/config.env`.
4. Ejecuta `gf-test` y comprueba que encuentra 1 test de ejemplo antes de escribir más.
5. Consulta el README del repositorio de gdUnit4Net para la versión instalada si alguna API de abajo no existe: la API de escena ha cambiado entre versiones mayores.

Ubicación: `tests/` dentro del proyecto Godot (para que `res://` funcione en tests de escena), con la misma estructura de carpetas que el código.

### Test unitario
```csharp
using GdUnit4;
using static GdUnit4.Assertions;

namespace MiJuego.Tests;

[TestSuite]
public class DamageCalculatorTest
{
    [TestCase]
    public void Critical_DoublesDamage()
        => AssertThat(DamageCalculator.Compute(baseDamage: 10, critical: true)).IsEqual(20);

    [TestCase(0, 0)]
    [TestCase(5, 5)]
    public void NonCritical_KeepsDamage(int input, int expected)
        => AssertThat(DamageCalculator.Compute(input, critical: false)).IsEqual(expected);
}
```

### Test de escena (patrón; verifica nombres exactos en tu versión)
```csharp
[TestCase]
[RequireGodotRuntime]
public async Task Player_MovesRight_WhenActionHeld()
{
    var runner = ISceneRunner.Load("res://scenes/player/Player.tscn");
    var player = runner.Scene() as Player;
    var start = player.Position.X;
    runner.SimulateActionPressed("move_right");
    await runner.SimulateFrames(30);
    runner.SimulateActionRelease("move_right");
    AssertThat(player.Position.X).IsGreater(start);
}
```

## 3. Alternativa: Chickensoft GoDotTest
Ejecuta los tests dentro del juego (`--run-tests`). Úsalo si el proyecto ya usa el ecosistema Chickensoft. `GF_TEST_FRAMEWORK="godottest"`.

## 4. Reglas para escribir tests
- Nombre: `Sujeto_Condición_Resultado`.
- Un comportamiento por test; nada de `Thread.Sleep`: frames simulados.
- Aleatoriedad con semilla fija inyectada.
- Un bug corregido = un test que lo reproduce (falla antes, pasa después).
- No testees el motor (que `MoveAndSlide` mueve): testea **tus** reglas.
- Si algo es difícil de testear, es señal de que la lógica está demasiado pegada a los nodos: propón el refactor.
