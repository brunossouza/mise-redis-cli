# mise-redis-cli

[English](README.md)

Um plugin de ferramenta do [mise](https://mise.jdx.dev/) para o
[`redis-cli`](https://redis.io/docs/latest/operate/oss_and_stack/install/install-stack/install-redis-cli/)
oficial independente. Ele instala apenas o cliente, não o servidor Redis.

## Requisitos

- Linux ou macOS em amd64/x86_64 ou arm64/aarch64.
- Uma versão recente do mise com suporte a plugins de ferramenta em Lua.
- `curl`, `xargs` e um shell POSIX para descobrir versões.
- Acesso à rede para GitHub e `packages.redis.io`.

O Windows não é suportado nativamente; use o WSL com uma arquitetura Linux suportada.

## Instalação e uso

```sh
mise plugins install redis-cli https://github.com/brunossouza/mise-redis-cli
mise ls-remote redis-cli
mise use --global redis-cli@latest
redis-cli --version
```

Para um projeto ou um comando pontual:

```sh
mise use redis-cli@8.8.0
mise exec redis-cli@8.10.0 -- redis-cli --version
```

Cada versão é instalada no diretório do mise, sem sudo. O mise gerencia a ativação,
a alternância e a remoção (`mise uninstall redis-cli@8.8.0`).

## Versões e verificação

O plugin descobre as tags do Redis pela API paginada do GitHub e verifica se
cada binário independente correspondente existe para o sistema operacional e
a arquitetura atuais. Também verifica o apontador `stable` do Redis. Apenas
artefatos confirmados para essa plataforma são listados, portanto os resultados
podem variar entre máquinas. Limites de requisições da API do GitHub e erros de
rede podem impedir a descoberta de versões; o mise pode usar seu token do GitHub
configurado. A verificação faz requisições HTTP concorrentes e pode demorar
mais em redes lentas.

O Redis não publica um índice completo dos binários independentes. Uma tag do
Redis não garante que um binário tenha sido publicado, e binários que não
correspondam nem a uma tag do Redis nem ao apontador `stable` podem não ser
descobertos. O servidor de pacotes retorna HTTP 403 para alguns artefatos
ausentes; o plugin trata 403 e
404 para candidatos individuais como indisponíveis e falha se o artefato estável
estiver inacessível. O mise também tenta instalar uma versão completa solicitada
explicitamente, mesmo quando ela não aparece na lista; a instalação só é
bem-sucedida se o binário e o checksum existirem.

O plugin considera tags de versões candidatas a lançamento do Redis, além das
tags estáveis. O mise normalmente exclui pré-lançamentos da resolução de versões;
use `mise ls-remote --prerelease redis-cli` ou a configuração `prereleases` do
mise para incluí-los. Habilitar pré-lançamentos também pode alterar a versão
selecionada por `latest`.

Os downloads usam os binários oficiais versionados e seus arquivos SHA-256; um
checksum ausente ou inválido interrompe a instalação. Checksums do mesmo servidor
detectam corrupção, mas não protegem contra uma origem comprometida.

## Possíveis melhorias

- Reduzir o tempo de descoberta de versões e o número de requisições de rede,
  por exemplo com cache ou um índice completo de binários do projeto original,
  caso seja disponibilizado.
- Considerar a compilação de versões históricas a partir do código-fonte do Redis
  quando não houver binários independentes, conforme a disponibilidade e a
  compatibilidade do código-fonte. Isso exigiria dependências e tempo adicionais.
- Melhorar a distinção entre artefatos ausentes e erros de acesso quando o
  servidor de pacotes responde com HTTP 403.
- Verificar assinaturas ou atestações caso o Redis as publique para esses binários.
- Ampliar os testes nas arquiteturas suportadas e em cenários de falhas de rede.

## Desenvolvimento

```sh
mise run test  # testes de hooks simulados e duas instalações reais em um diretório isolado do mise
mise run lint
mise run ci
```

O teste de integração requer acesso à rede. A CI é executada em Linux e macOS.

## Licença

MIT. Os binários do Redis têm seus próprios termos de licença; consulte o
[projeto original](https://github.com/redis/redis-cli-static).
