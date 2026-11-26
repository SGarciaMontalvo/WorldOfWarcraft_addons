# Guía de JcJ: Sacerdote de las Sombras en WoW: Forever

**Objetivo:** dejar de ser "malo" en JcJ. Esta guía cubre lo que de verdad decide
partidas en WoW: Forever (cliente `1.60.1`, interfaz `16001`, lanzado el 4 de
noviembre de 2026): build, rotación, control, defensa, estallido, matchups, campos de batalla,
mundo abierto, gear, consumables, errores típicos y un plan de práctica.

**Versión con iconos y mapas:** [`docs/Guia-JcJ-Sacerdote-de-las-Sombras.html`](../../docs/Guia-JcJ-Sacerdote-de-las-Sombras.html) (iconos de hechizo del cliente y mapas de los campos de batalla)

**Fecha de redacción:** 2026-11-24 · **Versión del juego:** 1.60.1 (build 1.60.1.71037)

> **Cómo leer los datos de esta guía.** Cada bloque lleva una marca:
> - ✅ **Confirmado**: verificado en datos del cliente o en guías de Forever.
> - 🔶 **Herencia clásica**: mecánica de WoW Classic/1.12 que aplica en Forever pero
>   que no he podido confirmar en el cliente. **Verifícalo en juego** antes de
>   apostar tu vida por ello.
>
> Los hotfixes de Blizzard cambian números casi cada semana. Contrasta con
> `/run` en el juego o con la wiki antes de un evento grande.

---

## 0. Resumen en 60 segundos

1. **Build JcJ: Disciplina 18 / Holy 0 / Sombra 33** (51 puntos). Las tres fuentes de
   referencia coinciden en lo que importa: **Desmayo 5/5**, **Silencio 1/1**,
   **Alarido psíquico mejorado 2/2**, **Forma de las Sombras 1/1**, **Resolución silenciosa 3/3**,
   **Martirio 2/2**, **Disciplinas gemelas 5/5**, **Enfoque interno 1/1**.
2. **Tu arma real es el control + los daño en el tiempo**, no el daño. daño en el tiempo en el grupo, miedo para
   melees, silencio para sanadores.
3. **Forma de las Sombras** = +10% daño sombra, −50% coste de maná, −15% daño físico recibido
   — **pero no puedes lanzar hechizos de sanación**. No actives Forma de las Sombras y luego
   te arrepientas.
4. **Desmayo** da 10% de probabilidad de **aturdir 3 s** con tus hechizos de sombra.
   Es un stun gratuito que la mayoría de Sacerdotes de las Sombras no usan.
5. **Silencia al sanador, no al sanador a medias.** El Silencio te da 5 s sin sanación.
6. **Despelleje mental (−50% velocidad) es tu herramienta de matar a distancia**, más que tu hechizo de daño.
7. **En WoW: Forever no hay arenas ni campos de batalla con rating.** El JcJ es
   campos de batalla (Warsong, Arathi, Alterac, Islas Darkspear), mundo abierto y
   eventos (Gurabashi Arena).
8. **El combate se gana con puntería, con no quedarte sin maná y por usar ni la mitad
   de tus herramientas.** La lista de errores del §12 es lo que más puntos te va a dar.

---

## 1. Tu repertorio en WoW: Forever

| Hechizo | Qué hace (confirmado) | Uso en JcJ |
|---|---|---|
| **Explosión mental** | Daño sombra instantáneo con **reutilización** (reducido 2,5 s por rango de *Explosión mental mejorada*) | Tu estallido principal, en movimiento |
| **Despelleje mental** | Canal 3 s, 63 daño sombra, **−50% velocidad de movimiento** | Kiting + daño; con *Despelleje mental mejorado* el freno baja a −20% (no lo cojas en JcJ) |
| **Palabra de las Sombras: dolor** | daño en el tiempo de 18 s base; *Improved SW:P* 2/2 → +12 s | daño en el tiempo principal, se aplica en movimiento |
| **Peste devoradora** | daño en el tiempo instantáneo; *Contagio devorador* → −50% maná y **salta al objetivo cercano cuando muere** | ¿Más de un enemigo? Contagio multiplica el daño |
| **Palabra de las Sombras: muerte** | Daño instantáneo; *Muerte temprana* → +30% de crítico bajo 20% de vida | Finish de objetivos bajos |
| **Alarido psíquico** | Miedo en área; *Alarido psíquico mejorado* 2/2 → −4 s de reutilización (≈22 s) | Tu anti-melee número uno |
| **Silencio** | Silencio 5 s + interrumpe el lanzamiento actual 3 s | Anti-sanador y anti-estallido |
| **Palabra de poder: escudo** | Escudo; *Improved PW: Shield* 3/3 en el build alternativo | Antes de la apertura de un Pícaro, no después |
| **Forma de las Sombras** | +10% daño sombra, −50% maná sombra, **+100% al bonus de crítico**, −15% daño físico recibido; **no puedes lanzar hechizos de sanación** | Hechizo de sostén y de supervivencia |
| **Abrazo vampírico** | Cura a la party un 20% de tu daño sombra durante 30 s | Sustain de grupo (ojo: nerf) |
| **Visión mental** | Visión de aura oscura ✅ | Util en mundo abierto para cazar stealth |
| **Desvanecerse** 🔶 | Auto-fade para romper el aggro | Al abrir un duelo o en cielo abierto |
| **Quemar maná** ✅ | Drena maná al enemigo | Contra sanadores que sobreviven a tu silencio |

**Hotfixes recientes que te afectan (✅, nov 2026):**

- **Abrazo vampírico**: la cura a la party baja del 20% al **10%** del daño sombra; tu
  cura personal **no** cambia. Úsalo por tu sostén, no por el del grupo.
- **Abrazo vampírico** ya no puede salir en crítico.
- **Contagio devorador** ya no salta desde critters.
- **Inspiración oscura** tenía bug de acumulación con varios Sacerdotes de las Sombras en el
  grupo (arreglado el 17/11).
- **Cure Disease / Abolish Disease** te sacaban de Forma de las Sombras (corregido).

> **Consecuencia táctica:** tu curación de party es flojo en el grupo.
> Compensa con **control** (que no se purga) en vez de intentar sanar.

---

## 2. Talentos JcJ

### 2.1 Build recomendado: 18 / 0 / 33 ✅

Árbol **Disciplina 18 / Holy 0 / Sombra 33** (51 puntos a nivel 60).

**Sombra (33)**

| Talento | Puntos | Por qué en JcJ |
|---|---|---|
| Enfoque de las Sombras | 3/5 | Hit: un Silencio resistido puede perder el pelea |
| **Desmayo** | **5/5** | 10% de probabilidad de **aturdir 3 s** con tus hechizos de sombra |
| Explosión mental mejorada | 3/5 | −7,5 s de reutilización: más ventanas de estallido |
| Palabra de las Sombras: dolor mejorada | 2/2 | +12 s de daño en el tiempo en todo el que toques |
| Alcance de las Sombras | 2/2 | +20% de rango: sobrevives fuera del alcance del melee |
| **Alarido psíquico mejorado** | **2/2** | −4 s de reutilización del miedo (≈22 s) |
| Despelleje mental | 1/1 | −50% de velocidad: tu matar a distancia |
| Inspiración oscura | 1/5 | Explosión mental y Despelleje mental canalizado dan Spirit a tu grupo |
| Abrazo vampírico | 1/1 | Requisito de Forma de las Sombras + sostén propio |
| Tejido de las Sombras | 3/3 | +2% daño sombra por stack (5 stacks) |
| **Silencio** | **1/1** | Silencio 5 s: apaga al sanador |
| Contagio devorador | 1/2 | −50% maná de Peste devoradora y el salto al morir |
| Muerte temprana | 2/2 | SW:Death +30% crítico bajo 20% |
| Oscuridad | 5/5 | +10% daño sombra |
| **Forma de las Sombras** | **1/1** | −15% daño físico recibido, −50% maná, +10% daño |

**Disciplina (18)**

| Talento | Puntos | Por qué en JcJ |
|---|---|---|
| Disciplinas gemelas | 5/5 | +5% a tus instantáneas, que es lo que casteas en movimiento |
| **Resolución silenciosa** | **3/3** | −15% a la duración de aturdimiento/miedo/silencio que te meten |
| Fuerza mental | 3/5 | +Intelecto = maná y crítico |
| **Martirio** | **2/2** | Tras un crítico cuerpo a cuerpo: 6 s de **Focused Casting** (no pierdes tiempo de casteo al recibir daño, +20% a interrupciones) |
| Agilidad mental | 3/3 | −10% maná a instantáneas: peleas largos |
| Enfoque interno | 1/1 | Siguiente hechizo gratis y +25% de crítico |
| Meditación | 1/3 | Regeneras maná mientras casteas |

### 2.2 Build alternativo: 20 / 0 / 31 ✅

**Disciplina 20 / Sombra 31** si prefieres **más sostén y escudo** y menos control:
sube *Fuerza mental* a 5/5 y **Palabra de poder mejorada: escudo 3/3**, y baja
*Tejido de las Sombras* a 2/3 y *Inspiración oscura* a 1/5.

**Elige así:**

- **18/0/33** si juegas JcJ en serio: quieres el stun extra, el rango extra y la
  cadena de control.
- **20/0/31** si te matan mucho en mundo abierto o vas a jugar BG con bandera:
  escudo, Intelecto y escudo más fiable.

### 2.3 Lo que NO debes llevar en JcJ ✅

- **Despelleje mental mejorado** (+20% daño, +10 yds, pero el freno pasa de −50% a −20%):
  en JcJ el freno vale más que el daño.
- Puntos de nivelación (talented, well-rested) y los nodos de JcJ inefectivos
  (*Field Medicine*, *Thrill of Adventure*: el cliente dice que no hacen nada en BGs).

### 2.4 Raza ✅

- **Horde**: **No-muerto (Undead)**. **Alianza**: **Humano** o **Enano**.
  (Valoración de la guía de referencia; la razón clásica: Human con *Will to Survive*
  y Undead con *Will of the Martyr*.)

### 2.5 Legacy Points (sistema nuevo de Forever) ✅

Cuentas de cuenta, **16 puntos por personaje** y 65 por cuenta. Para JcJ:

| Orden | Nodo | Rango | Efecto |
|---|---|---|---|
| 1 | **For Great Honor** | 5/5 | +10% de Honor ganado: el nodo que más acelera la subida de rango |
| 2 | **The Quick and the Dead** | 2/2 | +10% velocidad muerto y **hechizos sin coste de recursos 2 min tras resucitar** |
| 3 | Gourmand | 1/1 | +33% duración de la comida (prerrequisito de *Permanence*) |
| 4 | Permanence | 2/2 | Los buffs de grupo duran el doble: el equipo aguanta entre peleas |
| 5 | Reagent Economy | 1/1 | Sin reactivos de vendedor: una sesión de BG no se queda sin ellos |
| 6 | Gourmand | +2 | +100% duración de comida |
| 7 | Field Guide | 1/1 | −8% al reutilización de campamentos |
| 8 | Frequent Flier | 1/1 | −50% viajes en taxi: llegas antes a la zona de guerra |
| 9 | **High Alert** | 1/1 | +1 nivel de detección de stealth (**ineficaz en campos de batalla**) |

> Los Legacy Points son **de cuenta**: un reset en el entrenador te los devuelve para
> redistribuir. Un reset cuesta ~10 gold y cada uno posterior cuesta más: decide el
> reparto antes de pagar.

---

## 3. Rotación y prioridades

### 3.1 Contra un solo objetivo ✅

1. **Abre con Palabra de las Sombras: dolor** (se aplica en movimiento y dura 18 s + 12 s con el
   talento). Nunca entres a un pelea sin daño en el tiempo puesto.
2. **Peste devoradora** si tienes maná: el daño instantáneo + daño en el tiempo cierra la ventana
   de estallido.
3. **Explosión mental** en reutilización (es tu estallido).
4. **Despelleje mental** para llenar y para el freno.
5. **Palabra de las Sombras: muerte** para rematar, sobre todo bajo 20% de vida (+30% crítico).
6. **Abrazo vampírico** al inicio de la pelea (30 s de sostén).

### 3.2 Contra grupo ✅

- **Aplica SW:P y Peste devoradora a todo el que puedas alcanzar**: tu valor real
  es la presión multi-objetivo mientras te mueves.
- **Contagio devorador** hace que el daño en el tiempo salte al objetivo cercano cuando uno
  muere: en un grupo cerrado es multiplicador de daño.
- **No entres en el centro del grupo a por daño**: tu miedo en área (Alarido psíquico)
  vale mucho más como *defensa* (romper a un melee que viene a por ti) que como
  estallido (no mata a nadie).

### 3.3 La rotación en una frase

> daño en el tiempo primero → estallido en reutilización → miedo/silencio en la ventana correcta →
> daño en el tiempo a todo el grupo → nunca te quedes sin maná.

---

## 4. Control: tu identidad en JcJ

Tienes **tres capas de control** y la mayoría de jugadores usan solo una:

| Control | Skill | Dónde lo usas |
|---|---|---|
| **Stun** | Desmayo (10%, 3 s) | Contra el melee que ya está encima: es tu siguiente stun después del fear |
| **Fear en área** | Alarido psíquico (≈22 s de cd) | Rompe a melees que te persiguen y a sanadores agrupados |
| **Silencio** | Silencio (5 s) | Al sanador, **antes** de que empiece a curar |
| **Slow** | Despelleje mental (−50%) | Kiting permanente: es tu "arma" contra el chasing |
| **Interrupt** | Conterspell / Kick sobre ti 🔶 | They lo usan; tú lo previenes con Timing |

### 4.1 La cadena de control (lo que separa a los buenos de los malos)

```
Objetivo se acerca  →  Alarido psíquico (miedo, 3 s + 1 s con set JcJ)
                     →  Despelleje mental (freno −50%, aún en miedo o recién fuera)
                     →  Desmayo (stun si sale el 10%)
                     →  Silencio (5 s) para que no te curate ni te lance
```

**Reglas:**

- **Miedo primero, daño después.** El miedo compra 3 s en los que no te pegan.
- **Silencio al sanador, no al que te pega.** Si silencias al rogue, te cura el
  pala. Si silencias al pala, te mata el rogue.
- **No desperdicies el miedo en objetivo Murmur.** Guárdalo para cuando te van a
  matar o cuando vienen tres.
- **Cuenta los reutilizacións.** Alarido psíquico ≈22 s, Silencio 5 s, Desmayo es
  aleatorio pero lo veras como el stun del impacto.

### 4.2 Los interruptores enemigos que te matan 🔶

- **Kick (Pícaro) y Counterspell (Mago)** interrumpen tu escuela de sombra: te
  dejan sin daño. **Contrafactura:** no encadenes tu daño detrás de un canal largo
  si sabes que hay un kick cerca; alterna Explosión mental con daños en el tiempo; guarda maná y
  Freeze Potion/porciones.
- **Silencio, Fear o Stun.lock de otros Shadow Sacerdotes** 🔶 (mismo talento, mismo
  juego). Por eso **Resolución silenciosa 3/3** (−15% duración de CC sobre ti) es
  obligatorio: reduce tu tiempo incapacitado.
- **Stun de warrior, de paladin (Holy Shock) o de druida (Cyclone)** 🔶: el
  "peor" momento de un Shadow es el stun chain de un rogue. Tu defensa es
  **PW: Shield antes** y **Martirio/Focused Casting** para no perder el casteo.

---

## 5. Defensa: cómo dejar de morir

1. **Forma de las Sombras siempre** en JcJ: −15% daño físico recibido y −50% maná de sombra.
   El único coste real es **no poder sanarte**.
2. **Planifica la sanación.** Si entras en Forma de las Sombras, cuenta con Healing Wave /
   Sanación Inferior / Flash Heal **antes** de activarlo, o acepta que no te
   curas. "Entré en Forma de las Sombras y me morí porque necesitaba curarme" es el error
   número uno de Shadow novato.
3. **PW: Shield antes de la apertura**, no después del stun. Si esperas un opener
   de Pícaro, escudado; si esperas magia, no.
4. **Resolución silenciosa** acorta tus CC: 15% menos tiempo muerto.
5. **Martirio** te da Focused Casting (6 s) tras un crítico: sigues casteando
   aunque te peguen.
6. **Alcance de las Sombras (+20% rango)** es defensa: peleas a distancia y no te pueden
   alcanzar con el hacha.
7. **Abrazo vampírico** al principio de la pelea: cura por daño sombra. Ojo al nerf:
   la cura de grupo es la mitad.
8. **Free Action Potion** 🔶: contra miedo/desorientación es el consumible de los
   jugadores buenos. Llévalo siempre.
9. **Desmayo en contraataque**: cuando el melee te está pegando, tus golpes tienen
   10% de aturdirlo. No es mucho, pero cada stun que ganas es un golpe gratis.

---

## 6. Estallido: cómo matas en 5 segundos

- **Explosión mental** es tu estallido (instantáneo con reutilización). *Disciplinas gemelas* (5/5)
  le da +5% de daño a tus instantáneas.
- **Enfoque interno** → siguiente hechizo **gratis** y con +25% de crítico: úsalo en el
  Explosión mental del estallido o en el SW:Death de remate, no en cualquier cosa.
- **Muerte temprana**: SW:Death tiene +30% de crítico bajo 20% de vida → remata.
- **Tejido de las Sombras** (5 stacks) y **Oscuridad (+10%)** multiplican todo lo anterior.
- **Ventana tipo**: *Enfoque interno* → Explosión mental (crítico) → SW:P/DP activos → Despelleje mental
  mientras sale el siguiente Explosión mental → SW:Death si baja de 20%.
- **Congrupo**: no gastes el estallido en un objetivo que no vas a matar. El
  **Silencio** sobre el sanador mate más que 3 Explosión mental.

---

## 7. Maná y recursos

- **Forma de las Sombras** ya te reduce el maná de sombra a la mitad: no estás tan
  apretado como crees.
- **Agilidad mental 3/3** = −10% de maná a instantáneas.
- **Meditación** = regeneras maná mientras casteas.
- **Contagio devorador 1/2** = Peste devoradora a mitad de precio.
- **Tomas de maná** 🔶 (permanentes) y **Healthstones** ✅: en un BG de 40v40
  (Alterac) o en mundo abierto abierto, el maná es la diferencia entre ganar y
  perder.
- **Nunca entres en una pelea largo sin pociones.** Un Sacerdote de las Sombras seco es un
  Sacerdote de las Sombras inútil, y eso lo sabe todo el mundo en la cola de BG.
- **Abrazo vampírico** no consume maná y te cura: úsalo aunque no cure al grupo.

---

## 8. Enfrentamientos: qué hacer contra cada clase ✅/🔶

| Rival | Tu plan | Peligro principal |
|---|---|---|
| **Pícaro** | Escudo antes del opener; miedo en cuanto salga del stealth (no antes); SW:P + DP para que no vuelva a stealth; **no** te quedes quieto tras el fear | Cadena de stun: te matan antes de que tu CC exista |
| **Guerrero** | Alarido psíquico y Despelleje mental lo mantienen lejos; Forma de las Sombras reduce el daño que entra | Ejecución: si te queda <30% de vida, mueres en un momento |
| **Mago** | Silencia sus casts grandes (Polymorph, Arcane Power); cuidado con Counterspell sobre tu sombra | Te borra el daño con un solo interrupt |
| **Brujo** | Fight largo de daños en el tiempo: aplica los tuyos pronto; elimina sus efectos; silencia si va a castar Fear | Sus daño en el tiempo + su Healing: no dejes que te cure |
| **Paladín** | Silencio y Quemar maná limitan su sanación; temes su estallido físico tras Inhibition | Cura constante: sin Silencio no hay kill |
| **Druidao** | Mismo plan que paladín; su CC en área (Cyclone) es lo que más daño te hace | Te curan en forma oso (bear) si no lo controlas |
| **Sacerdote** | **Gana quien silencia primero**; Resolución silenciosa te da ventaja en la cadena | Dispel: se lleva tus daños en el tiempo |
| **Chamán** | Quemar maná y Silencio frenan su sanación; su interrupt te corta la escuela | Totems y Nature's Grasp 🔶 |
| **Cazador** | Pet = melee: miedo + Despelleje mental; concéntrate en elSummon de la marca 🔶 | Mortal Shot te mata en un instante si no lo controlas |

**Regla universal:** el CC que se usa a la defensiva (fear para sobrevivir) **siempre**
vale más que el CC que se usa a la ofensiva. Si dudas, tira el miedo.

---

## 9. Campos de batalla

**No hay arenas ni BGs con rating en WoW: Forever (al lanzamiento).** El JcJ
organizado son los campos de batalla con el sistema de Honor y Rangos.

| BG | Tamaño | Objetivo | Cómo lo juega un Shadow |
|---|---|---|---|
| **Garganta Grito de Guerra** | 10 vs 10 | 3 capturas de bandera | Empuja la línea central, usa el miedo en el punto y corre al bosque cuando tengas que disengagear |
| **Cuenca de Arathi** | 15 vs 15 | 5 bases, control de puntos | Los grupos cerrados son tu casa: daño en el tiempo a todo el grupo, miedo en la base disputada |
| **Islas Darkspear** | 15 vs 15 | 4 bases + bandera central, 2.000 puntos | Los puentes y pasarelas son chokepoints: el miedo en el puente vale un punto |
| **Valle de Alterac** | 40 vs 40 | Matar al general enemigo | Lento y largo: **maná y pociones**, no gastes estallido en trash |

### 9.1 Islas Darkspear (el nuevo) ✅

- Zona: dos islas frente a Dustwallow Marsh, unidas por puentes.
- Niveles 30–60. Primer equipo a **2.000 puntos**.
- Las bases dan puntos por tiempo (más si controlas más bases); llevar la bandera
  desde el centro da una ráfaga de puntos que crece con las bases que tengas.
- **El agua mata**: hay tiburones. Los puentes son la única forma de cruzar y ahí
  se concentran las peleas.
- **Deja 1-2 defensores por base**: una base vacía se pierde gratis.
- Lleva daño a distancia y control: quien tiene el high ground y los chokepoints gana.
- Cuando vayas ganando, lleva la bandera a tu base **más segura**, no a la más cercana.
- Entrar: battlemaster de la capital o en la base de tu facción en Barrens
  (Merchant Coast para Horde, Northwatch para Alianza).
- Turna las misiones de la BG en tu base: Honor y reputación extra.

### 9.2 Disciplina de BG que te va a subir el ratio

- **No entres en peleas donde no puedes kitar.** El Shadow es un caster de rango:
  si te meten en un pasillo 2 contra 5, has perdido el apoyo, no la pelea.
- **Tu prioridad en una pelea de grupo:Silencio al sanador, miedo al que te viene.**
- **Vigila los flancos.** El 70% de las muertes en BG no son por el frente.
- **Retirada con daños en el tiempo puestos.** Si vas a morir, al menos deja SW:P/DP: el intercambio
  de daño sigue ganando puntos.
- **Mueres mucho en Alterac.** Considera no entrar en ese BG hasta que controles
  el consumo de maná.

---

## 10. Mundo abierto y reglas de servidor JcJ ✅

- WoW: Forever tiene **cuatro reglas de servidors**: **Normal**, **JcJ**, **RP** y **RP-JcJ**.
  En el reglas de servidor **JcJ** toda tu cuenta juega **una sola facción** (si creas Alianza,
  ya no puedes crear Horde), hay **combate abierto** en zonas disputadas y Blizzard
  limita la densidad de jugadores por zona para que el mundo no esté masificado.
- Las Reps de Darkspear (**Darkspear Raiders** para Horde, quarter-master *Creeg
  Bothunk* en Merchant Coast 65.0,34.4; **Theramore Expeditionary Force** para
  Alianza, *Bryanna Embreeze* en Northwatch 63.4,58.6) venden **abalorios (Friendly),
  anillos y collares (Honored) y épicos (Exalted)**, en versiones 28/38/48/58: equipo
  JcJ **desde el nivel 28**.
- **Gurabashi Arena**: evento de mundo abierto con recompensas de Honor/Rangos.
- **Eventos de mundo abierto** dan Rank Points y Honor; los achievements cuentan.

**Reglas de supervivencia en mundo abierto:**

1. **Nunca persigas a nadie solo.** Persigue en grupo o no persigas.
2. **Vigila los puntos de resurrectión** y las rutas de emboscada (el cliente ya
   avisa de zonas "de shard" 🔶).
3. **Escondete para cargar tu Forma de las Sombras** antes de entrar en una pelea.
4. **Un jugador con maná llena (un "clase" de la cola) es un jugador al que puedes
   kullear.** En mundo abierto la gente usa skirmish 🔶.
5. **Si te matan mucho, baja el riesgo**: niveles más bajos, zonas menos concurridas,
   y aprende a usar **Desvanecerse** 🔶 / **Stealth** para romper la chase.

---

## 11. Equipo, Honor y rangos

### 11.1 El sistema ✅

- **Honor** = moneda que compra equipo JcJ (set azul y set épico).
- **Rank Points** = suben los **14 rangos** originales (1–14), con **tope semanal**
  (del orden de 24.750 RP para el rango 14: la subida tarda meses).
- **Marks of Honor**: 3 por victoria, 1 por derrota; 3 marcas = 100 de reputación de
  Darkspear.
- Cada semana **un campo de batalla está destacado** y da Honor y RP extra: **enfócate
  en ese**.
- Para comprar un épico necesitas el azul + un **Emboldened Seal**, y los sellos
  requieren rango.

| Rango | Desbloquea |
|---|---|
| 1 | Tabardo |
| **2** | **Trinket JcJ** |
| 3 | Capas |
| 4 | Collar |
| 5 | Pociones de combate |
| 6 | Tabardo |
| 7 | Estandarte de batalla |
| 8 | Brazales y cinturón épicos |
| 9 | Botas épicas |
| 10 | Guantes épicos |
| 11 | Monturas |
| 12 | Piernas y hombros épicos |
| 13 | Pecho y yelmo épicos |
| 14 | Armas épicas |

### 11.2 sets de Sacerdote ✅

Cuatro sets "Investiture" (Champion's, Lieutenant Commander's, Field Marshal's,
Warlord's) con los mismos tres bonuses: **+20 Aguante**, **+1 s de duración de
Alarido psíquico** y hasta **+44 sanación y +15 daño de hechizo**. Los tres te importan.

### 11.3 Prioridad de stats ✅

**Aguante → daño de hechizo → acierto de hechizo → Intelecto.**
El Aguante primero es lo que te hace survive en JcJ; el Intelecto va al final
porque en JcJ lo que te mata no es quedarte sin maná, es que te revienten.

### 11.4 Consumables ✅/🔶

- **Free Action Potion** 🔶 — contra miedo/desorientación. Imprescindible.
- **Pociones de maná** ✅ y **Healthstones** ✅.
- **Comida**: con *Gourmand* + *Permanence* los buffs duran el doble.
- **Ingeniería** 🔶: bombas y granadas (en clásico, *Flash Grenade* y *Saronite
  Bomb* eran el motivo por el que un Shadow no podía.play en abierto). Comprueba
  qué gadgets vende el ingeniero en Forever ("But Wait... There's More!").
- **Costura o encantamiento** como segunda profesión.

---

## 12. Los 10 errores que te están costando las partidas

Este es el apartado que más te va a subir el MMR. Léelo con la partida abierta al lado.

1. **Entrar a la pelea sin daño en el tiempo.** Palabra de las Sombras: dolor primero, siempre, aunque parezca
   que "no haces nada".
2. **Activar Forma de las Sombras y luego querer curarte.** Forma de las Sombras = sin sanación.
   Si vas a necesitar heal, sácalo antes de activarlo.
3. **No tirar el miedo.** Alarido psíquico no es "para cuando tenga a 4 personas": es
   para cuando te viene un warrior encima. Su reutilización es 22 s; usarlo mal es
   perderlo.
4. **Silenciar al que te pega en vez de al que te cura.** Silencio al sanador, siempre.
5. **Quedarse sin maná.** Forma de las Sombras, Agilidad mental y las pociones existen para
   esto. Si un pelea dura más de 20 s y estás seco, has fallado la preparación.
6. **Ignorar Desmayo.** 10% de stun por impacto: úsalo contra el melee encima de ti.
7. **Ir al centro del grupo a hacer daño.** Tu valor es el daño en el tiempo en área + el miedo
   defensivo. Morir en el medio es tirar la partida.
8. **No usar PW: Shield.** El escudo se usa **antes** de la apertura.
9. **Confiar solo en los daños en el tiempo.** Paladínes, Sacerdotes y Chamanes los purgan. Tu
   plan B es el control (fear/silencio/stun), que no se purga.
10. **No medir nada.** Si no sabes cuántas muertes por BG tienes ni cuánto maná te
    queda, no puedes mejorar. §13.

---

## 13. Plan de práctica (4 semanas)

### Semana 1 — El toolkit

- Duelos 1v1 en zona segura (con y sin equipo de guerra, que en el reglas de servidor JcJ
  es donde se pega 🔶).
- Objetivo: **usar miedo, silencio y stun al menos una vez cada uno por pelea**.
- Aprende a ver los counters (kick, counterspell, stun) y a parar de castear cuando
  te van a interrumpir.

### Semana 2 — La presión multi-objetivo

- En Arathi o Darkspear, céntrate en **aplicar SW:P + Peste devoradora a 3+ objetivos**.
- Practica **Contagio devorador**: mata a alguien y mira cómo salta el daño en el tiempo.

### Semana 3 — La defensa

- Objectivo: **no morir por la misma razón dos veces seguidas**. Apunta en un bloc
  de notas cada muerte: "me mató X porque no tenía Y".
- Trabaja Forma de las Sombras, PW: Shield y el uso de la **unstoppable** (el hechizo que no
  se puede interrumpir).

### Semana 4 — La revisión

- Revisa las notas de la semana 3 y decide **un solo cambio** para la semana 5
  (un talento, un consumible, un hábito). Cambiar cinco cosas a la vez no se puede
  medir.

### Métricas que debes mirar (anótalas)

| Métrica | Objetivo |
|---|---|
| Muertes por BG | Bajando semana a semana |
| % de peleas en los que usaste miedo | > 80% |
| % de peleas en los que silenciaste a un sanador | > 50% |
| Maná al final de un pelea | Nunca por debajo del 20% |
| Dots activos a la vez | 3+ en peleas de grupo |
| Kills asistidas | Sube cuando el CC es correcto |

---

## 14. Addons y avisos en pantalla

En este repo ya tienes:

| Addon | Estado | Para qué te sirve |
|---|---|---|
| **InnerReminder** | v0.1.0, sin comprobar en juego | Te avisa si **Fuego Interno** no está activo. Ojo: en este cliente Fuego interno es el rediseño TBC (+5% crítico, 20 cargas, sin reutilización, 10 min) y **se consume al lanzar hechizos de sombra**, no "con cada golpe" |
| **FelWatch** | v0.1.0, sin comprobar en juego | Vida/maná, zona, tiempo de sesión, contador de muertes, consumables (Healthstone) |
| **Baglock** | v0.1.0, sin comprobar en juego | Bloquea objetos para no venderlos por error |

> **Limitación real de la interfaz en este cliente:** en combate, vida, maná, auras,
> reutilizacións ycasts llegan como *secret values* (no se pueden comparar ni formatear).
> Por eso InnerReminder, **durante el combate, muestra "desconocido" en vez de
> regañarte**: es el comportamiento correcto, no un fallo.

**Candidatos siguientes (los que más te ayudan en JcJ)**, por orden:

1. **Alertas de CC enemigo** (tipo BigDebuffs) — el mayor éxito en JcJ es saber
   *antes* que te van a aturdir. **Vía viable:** la búsqueda de aura por *spell id*
   (`C_UnitAuras.GetUnitAuraBySpellID`) y por *nombre*
   (`C_UnitAuras.GetAuraDataBySpellName`) **sí funciona** con auras secretas; lo que
   peta es la API por índice o slot (`C_UnitAuras` con índice) y la lectura de campos
   del struct de aura. Es decir: podemos saber *si* hay un stun, no leer sus números.
2. **Tracker de uptime de daño en el tiempo** (Palabra de las Sombras: dolor, Peste devoradora, Despelleje mental) —
   el número que más directamente explica tu daño. Con la misma vía por spell id
   puedes detectar "SW:P está puesto"; para medir *cuánto* dura hace falta el
   framework AuraContainer.
3. **Tracker de reutilizacións** (Alarido psíquico, Silencio, Explosión mental) — los reutilizacións
   son secretos en combate pero **se pueden leer fuera de combate**, que es justo
   donde un recordatorio pre-pull vale.
4. **Tracker de Rezo de entereza** — mismo patrón que InnerReminder, coste
   mínimo, y es un buff que se consume con el daño.

Instálalos en `World of Warcraft\_classic_beta_\Interface\AddOns\` y `/reload`.

**Aviso honesto:** ninguno de los tres addons se ha visto todavía en el juego (falta
la comprobación en el PC de juego), y sigue sin confirmarse si
`StatusBar:SetValue` acepta un valor secreto en Forever. No cuentes con que un
addon te salve la partida: la guía de arriba es la que decide tus peleas.

---

## 15. Glosario rápido

| Término | Significado |
|---|---|
| **daño en el tiempo** | Daño por tiempo (SW:P, Peste devoradora) |
| **CC / Control** | Stun, fear, silence, freno, root: todo lo que impide actuar |
| **Burst** | Ráfaga de daño concentrada |
| **Kiting** | Pelear manteniendo distancia mientras haces daño |
| **Hard CC** | Stun y fear: no puedes actuar de ninguna forma |
| **Soft CC** | Slow y silence: limitan pero no paran del todo |
| **SS** | Maligno de las Sombras: el pet del Sacerdote de las Sombras 🔶 (no confirmado en Forever) |
| **Legendario** | En WoW: Forever, las armas legendarias sonadinámicas y suben de nivel 🔶 |

---

## 16. Léxico oficial: inglés → castellano

Correspondencia con la traducción oficial de Blizzard que usa el cliente en castellano.

| Inglés | Castellano (oficial) |
| --- | --- |
| Mind Blast | Explosión mental |
| Mind Flay | Despelleje mental |
| Shadow Word: Pain | Palabra de las Sombras: dolor |
| Shadow Word: Death | Palabra de las Sombras: muerte |
| Devouring Plague | Peste devoradora |
| Psychic Scream | Alarido psíquico |
| Silence | Silencio |
| Power Word: Shield | Palabra de poder: escudo |
| Power Word: Fortitude | Rezo de entereza |
| Shadowform | Forma de las Sombras |
| Vampiric Embrace | Abrazo vampírico |
| Shadowfiend | Maligno de las Sombras |
| Fade | Desvanecerse |
| Mana Burn | Quemar maná |
| Inner Fire | Fuego interno |
| Blackout | Desmayo |
| Shadow Weaving | Tejido de las Sombras |
| Silent Resolve | Resolución silenciosa |
| Martyrdom | Martirio |
| Twin Disciplines | Disciplinas gemelas (nombre derivado) |
| Improved Mind Flay | Despelleje mental mejorado (nombre derivado) |
| Devouring Contagion | Contagio devorador (nombre derivado) |
| Early Demise | Muerte temprana (nombre derivado) |
| Dark Inspiration | Inspiración oscura (nombre derivado) |
| Warsong Gulch | Garganta Grito de Guerra |
| Arathi Basin | Cuenca de Arathi |
| Alterac Valley | Valle de Alterac |
| Islas Darkspear | Islas Darkspear (sin traducción oficial publicada) |
| Grand Marshal / High Warlord | Gran Mariscal / Alto Señor de la Guerra |
| cooldown | tiempo de reutilización |
| crowd control | control de multitudes |
| burst | estallido |
| damage over time | daño en el tiempo |

Los cinco talentos marcados como *derivado* son exclusivos de Forever: no tienen ficha pública
en Wowhead, así que su nombre sigue la traducción oficial del hechizo que mejoran.

---

## 17. Fuentes

Datos del cliente y guías de Forever consultadas el 2026-11-24:

- WoW: Forever Shadow Sacerdote Talents (build del cliente 1.60.1.70338) —
  <https://elitistgaming.com/guides/wow-forever-talents/priest/shadow>
- Shadow Sacerdote JcJ guide (actualizado 11/11/2026) —
  <https://wowforeverbuilds.com/guide/shadow-priest-pvp-guide>
- Shadow Sacerdote Guide & Build: raid y JcJ (talent trees del cliente 1.60.1.70862) —
  <https://eternadex.com/en/klassen/priester/schatten/>
- WoW Forever JcJ Guide: Islas Darkspear, Honor y rangos —
  <https://www.hardcorehelper.com/forever/guides/wow-forever-pvp-guide>
- How JcJ Progression in WoW: Forever works (Blizzard) —
  <https://news.blizzard.com/en-us/article/24303316/how-pvp-progression-in-world-of-warcraft-forever-works>
- WoW: Forever Now Live! (Blizzard) —
  <https://news.blizzard.com/en-us/article/24315820/world-of-warcraft-forever-now-live>
- Hotfixes de Shadow Sacerdote de noviembre de 2026 —
  <https://news.blizzard.com/en-us/article/24315281/wow-forever-hotfixes-november-23-2026>

**Aviso:** las guías de la web para Forever son *theorycraft* y cambian con cada
hotfix. Cuando algo de esta guía contradiga tu cliente, **el cliente manda**.
