# Message à envoyer au support Qonto

À copier dans le chat du support Qonto (ou par e-mail), depuis ton compte.

---

Bonjour,

Nous utilisons l'API Qonto (clé d'API de notre organisation, en lecture) depuis notre outil interne, hébergé chez Cloudflare (Workers / Pages).

Depuis le 25 décembre, nos appels sont refusés par votre pare-feu, pas par l'API elle-même :

- réponse HTTP 403, page HTML « Attention Required! | Cloudflare », sans corps JSON ;
- dès le premier appel, `GET /v2/organization` ;
- dernier refus : 27 décembre 2026 à 05:30 UTC, identifiant Cloudflare (cf-ray) `a705ef7facd61388-CDG` ;
- refus précédents : du 25 décembre 21:30 UTC au 26 décembre 13:30 UTC, puis de nouveau depuis le 26 décembre 18:30 UTC ;
- entre les deux, un appel est passé normalement (26 décembre 13:30 UTC), avec la même clé.

Nous faisons très peu d'appels : quatre lectures par jour au plus, aucune la nuit, et six heures d'attente après un refus.

Pouvez-vous regarder pourquoi votre pare-feu bloque ces appels, et autoriser les appels à l'API faits avec notre clé depuis Cloudflare Workers ? Si une règle précise est en cause (adresse IP, en-tête, fréquence), dites-nous laquelle et nous nous y conformerons.

Merci d'avance.
