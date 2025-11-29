fn create_game()
	emite un evento con el game id

------------------------------------------------------------

fn join_game(game_id: u32)
	se crea la ronda del juego
	se elige la condicion de forma aleatoria

------------------------------------------------------------

en ambos frontend se mezcla(aunque alguien las podria elegir a las cartas) y obtienen 3 cartas, 
se hashean esas 3 cartas y envian al contrato

utilizar esta forma para hacer el hash
use std::hash::poseidon;
poseidon::bn254::hash_2([a, b]);


como se genera el hash de la mano?
result = poseidon::bn254::hash_2([a, b]);
result = poseidon::bn254::hash_2([result, c]);
// revisar si se puede pasar un span con los 3 valores


fn submit_hand_commitment(game_id: u32, hash: u256)
	cuando reparto hago el submit, ambos usuarios lo hacen

------------------------------------------------------------

fn resolve_condition(game_id: u32, player_selection: bool)
	ambos usuarios lo hacen

------------------------------------------------------------

fn resolve_challenge(game_id: u32, player_selection: bool)

------------------------------------------------------------

los campos publicos son game_id, hand_commitment, condition_id, comparator, value, suit, si la condicion no lo necesita va 0.

A -> 1
J -> 11
Q -> 12
K -> 13

fn submit_proof(game_id: u32, proof: Span<felt252>)
	ambos usuarios lo hacen pero lo ejecuta el frontend por atras
	cuando se suben las 2 pruebas:
		- se ejecuta toda la logica y se calcula los puntos/vida
		- al final de crea otra ronda y volvemos al resolve_condition hasta que alguien pierda

------------------------------------------------------------

REGLAS IMPLEMENTADAS EN EL CIRCUITO NOIR
=========================================

El circuito en src/main.nr valida 13 tipos de condiciones diferentes.
Cada condición se identifica por su condition_id.

REPRESENTACIÓN DE CARTAS:
Las cartas se representan como [valor, palo, valor, palo, valor, palo] donde cada valor es un u8.
- A -> 1
- 2-10 -> 2-10
- J -> 11
- Q -> 12
- K -> 13

HASH DE COMPROMISO (COMMITMENT):
Se utiliza Pedersen hash en lugar de Poseidon para compatibilidad con Noir 1.0.0-beta.15:
```
use std::hash::pedersen_hash;
let temp = pedersen_hash([card1, card2]);
let commitment = pedersen_hash([temp, card3]);
```

CONDICIONES IMPLEMENTADAS:

**Condición 1: Suma mayor que X**
- condition_id: 1
- Parámetros: value (umbral)
- Valida que la suma de las 3 cartas sea mayor que X
- Ejemplo: value=20 → valida que suma > 20

**Condición 2: Suma menor que X**
- condition_id: 2
- Parámetros: value (umbral)
- Valida que la suma de las 3 cartas sea menor que X
- Ejemplo: value=10 → valida que suma < 10

**Condición 3: Exactamente X cartas de un palo específico**
- condition_id: 3
- Parámetros: value (cantidad), suit (palo)
- Valida que tengas exactamente X cartas del palo especificado
- Ejemplo: value=2, suit=1 → exactamente 2 cartas del palo 1

**Condición 4: Exactamente X cartas pares**
- condition_id: 4
- Parámetros: value (cantidad)
- Valida que tengas exactamente X cartas con valor par
- Ejemplo: value=2 → exactamente 2 cartas pares

**Condición 5: Exactamente X cartas impares**
- condition_id: 5
- Parámetros: value (cantidad)
- Valida que tengas exactamente X cartas con valor impar
- Ejemplo: value=3 → las 3 cartas son impares

**Condición 6: Exactamente X cartas de un valor específico**
- condition_id: 6
- Parámetros: value (cantidad), suit (reusado como valor_objetivo)
- Valida que tengas exactamente X cartas del valor especificado
- Ejemplo: value=2, suit=7 → exactamente 2 cartas con valor 7

**Condición 7: Exactamente X cartas iguales (pares/tríos)**
- condition_id: 7
- Parámetros: value (cantidad de cartas que deben coincidir)
- Valida que tengas exactamente X cartas con el mismo valor
- Ejemplo: value=2 → tienes un par (dos cartas del mismo valor)
- Ejemplo: value=3 → tienes un trío (tres cartas del mismo valor)

**Condición 8: Exactamente X cartas menor/mayor/igual a un valor**
- condition_id: 8
- Parámetros: value (cantidad), comparator (0=igual, 1=mayor, 2=menor), suit (reusado como umbral)
- Valida que tengas exactamente X cartas que cumplan la comparación
- Ejemplo: value=2, comparator=1, suit=5 → exactamente 2 cartas mayores a 5

**Condición 9: X cartas distintas (sin repetir valor)**
- condition_id: 9
- Parámetros: value (cantidad de cartas distintas)
- Valida que tengas exactamente X cartas con valores diferentes
- Ejemplo: value=3 → las 3 cartas tienen valores distintos

**Condición 10: Cartas de exactamente X palos distintos**
- condition_id: 10
- Parámetros: value (cantidad de palos distintos)
- Valida que tus cartas sean de exactamente X palos diferentes
- Ejemplo: value=3 → las 3 cartas son de palos diferentes
- Ejemplo: value=1 → las 3 cartas son del mismo palo

**Condición 11: Carta más alta comparada con X**
- condition_id: 11
- Parámetros: comparator (0=igual, 1=mayor, 2=menor), value (umbral)
- Valida que tu carta más alta cumpla la comparación
- Ejemplo: comparator=1, value=10 → tu carta más alta es mayor que 10

**Condición 12: Carta más baja comparada con X**
- condition_id: 12
- Parámetros: comparator (0=igual, 1=mayor, 2=menor), value (umbral)
- Valida que tu carta más baja cumpla la comparación
- Ejemplo: comparator=2, value=5 → tu carta más baja es menor que 5

**Condición 13: Al menos X cartas de un palo específico**
- condition_id: 13
- Parámetros: value (cantidad mínima), suit (palo)
- Valida que tengas al menos X cartas del palo especificado
- Ejemplo: value=2, suit=3 → al menos 2 cartas del palo 3

PARÁMETROS DEL COMPARATOR:
- 0: igual (==)
- 1: mayor que (>)
- 2: menor que (<)

CAMPOS PÚBLICOS DEL CIRCUITO:
- game_id: identificador del juego
- hand_commitment: hash de compromiso de la mano
- condition_id: ID de la condición a validar (1-13)
- comparator: tipo de comparación (0, 1, 2)
- value: valor de la condición
- suit: palo (o 0 si no se necesita)

COMANDOS ÚTILES:
```bash
nargo test          # Ejecutar todos los tests
nargo compile       # Compilar el circuito
nargo check         # Verificar errores sin compilar
```