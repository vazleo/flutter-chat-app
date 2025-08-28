# App de Tarefas com Chat IA em Flutter
## Visão Geral
Este é um aplicativo completo de lista de tarefas (To-Do List) desenvolvido em Flutter. O grande diferencial do projeto é a integração com um assistente de chat inteligente, que utiliza um backend com GPT para ajudar o usuário a criar e organizar suas tarefas de forma conversacional.

O projeto foi intencionalmente desenvolvido em um único arquivo para ser facilmente testado em ambientes online como o DartPad, demonstrando a capacidade de estruturar um aplicativo funcional mesmo sob essa restrição.

## Funcionalidades Principais
✅ Autenticação de Usuário: Sistema completo de Login e Cadastro para persistência de dados por usuário.

📝 Gerenciamento de Tarefas: Crie, complete, reordene e exclua tarefas com uma interface intuitiva e gestos de deslizar.

✨ Animações Fluidas: Tarefas concluídas deslizam e inclinam-se para suas novas posições, proporcionando um feedback visual elegante e melhorando a experiência do usuário.

🤖 Chat com Assistente IA: Converse com um assistente para planejar eventos e atividades. O backend, conectado ao GPT, interpreta as conversas e sugere listas de tarefas relevantes.

🧠 Fluxo de Decisão Inteligente: Ao receber uma lista de tarefas do chat, o usuário pode optar por:

Criar uma nova lista (substituindo as tarefas atuais).

Adicionar as novas tarefas à lista existente.

Apenas visualizar a sugestão e continuar a conversa.

🧭 Navegação Simplificada: Um menu lateral (Drawer) permite alternar facilmente entre a tela de tarefas, o chat e iniciar novas conversas.

## Arquitetura e Tecnologias
Frontend: Desenvolvido 100% em Flutter com a linguagem Dart, focando em uma componentização clara e gerenciamento de estado local (StatefulWidget).

Comunicação com Backend: O aplicativo consome uma API REST para todas as operações de backend, incluindo:

Autenticação de usuários (gerenciamento de tokens JWT).

Persistência de dados (armazenamento de conversas e tarefas no banco de dados).

Interação com o modelo de linguagem GPT para as respostas do chat, onde a API atua como um intermediário, processando as requisições e as respostas da IA.

Estrutura de Código: Como um desafio e requisito, todo o código foi consolidado em um arquivo único (main.dart). Esta abordagem demonstra a capacidade de organizar a lógica de UI, estado e serviços de forma coesa, mesmo sem a separação tradicional de arquivos.

## Como Executar
A maneira mais simples de testar este aplicativo é através do DartPad.

Acesse https://dartpad.dev.

Copie todo o conteúdo do arquivo main.dart deste repositório.

Cole o código no editor do DartPad.

Clique em Run para executar o aplicativo na interface web.

## Objetivo do Projeto
Este projeto serve como uma peça de portfólio para demonstrar habilidades práticas no desenvolvimento de aplicativos móveis com Flutter. Ele abrange desde a construção de interfaces de usuário ricas e animadas até a integração com serviços de backend complexos, mostrando proficiência em:

Desenvolvimento de UI com Flutter.

Gerenciamento de estado em um escopo controlado.

Consumo de APIs REST e manipulação de JSON.

Implementação de animações para uma UX aprimorada.

Integração de funcionalidades baseadas em IA para criar uma experiência de usuário mais inteligente e interativa.
