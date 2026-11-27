-- VIXLEGEN V8 - BANCO COMPLETO (MySQL 8.0+)
-- INSTALACAO LIMPA APENAS: 14 tabelas originais + 4 tabelas do chat.
-- Nao executar em banco com objetos existentes. Para bancos existentes,
-- use IA-completo.sql se faltar a migracao da IA (backup primeiro).
-- Nao executar com opcao --force. DDL MySQL nao e transacional.
-- Sem usuarios, senhas ou dados de processos reais; seeds originais preservados.
CREATE DATABASE IF NOT EXISTS `VixLegenDB`
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `VixLegenDB`;
-- INICIO ESTRUTURA V8
SET NAMES utf8mb4;

-- 1 - CATEGORIAS / PERMISSOES
CREATE TABLE `categoria` (
    `codigo_categoria` BIGINT NOT NULL AUTO_INCREMENT,
    `descricao` VARCHAR(255) NOT NULL,
    `nivel_acesso` INT NOT NULL,
    `limite_processos_simultaneos` INT NOT NULL,
    `permissao_visualizar` TINYINT(1) NOT NULL DEFAULT 1,
    `permissao_editar` TINYINT(1) NOT NULL DEFAULT 0,
    `permissao_excluir` TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (`codigo_categoria`),
    UNIQUE KEY `uk_categoria_descricao` (`descricao`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2 - ESCRITORIOS / EMPRESAS (isolamento de dados por organizacao)
CREATE TABLE `empresas` (
    `id_empresa` BIGINT NOT NULL AUTO_INCREMENT,
    `nome` VARCHAR(160) NOT NULL,
    `criador_usuario_id` BIGINT NULL,
    PRIMARY KEY (`id_empresa`),
    UNIQUE KEY `uk_empresa_criador` (`criador_usuario_id`)
    -- Sem FK para criador_usuario_id: o modelo Java nao define tal relacao;
    -- a conta e criada antes da empresa no fluxo de cadastro.
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3 - USUARIOS (o backend usa @Table(name = "usuarios"))
CREATE TABLE `usuarios` (
    `id_usuario` BIGINT NOT NULL AUTO_INCREMENT,
    `primeiro_nome` VARCHAR(255) NOT NULL,
    `ultimo_nome` VARCHAR(255) NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `senha_hash` VARCHAR(255) NOT NULL,
    `telefone` VARCHAR(255) NOT NULL,
    `cpf` VARCHAR(255) NOT NULL,
    `rg` VARCHAR(255) NOT NULL,
    `empresa` VARCHAR(255) NOT NULL,
    `empresa_organizacao_id` BIGINT NULL,
    `numero_oab` VARCHAR(255) NOT NULL,
    `data_nascimento` DATE NOT NULL,
    `estado` VARCHAR(255) NOT NULL,
    `cidade` VARCHAR(255) NOT NULL,
    `cep` VARCHAR(255) NOT NULL,
    `ativo` TINYINT(1) NOT NULL DEFAULT 1,
    `auth_version` BIGINT NULL DEFAULT 0,
    `foto_perfil` LONGTEXT NULL,
    `categoria_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_usuario`),
    UNIQUE KEY `uk_usuarios_email` (`email`),
    UNIQUE KEY `uk_usuarios_cpf` (`cpf`),
    UNIQUE KEY `uk_usuarios_rg` (`rg`),
    KEY `idx_usuario_categoria` (`categoria_id`),
    KEY `idx_usuario_empresa` (`empresa_organizacao_id`),
    CONSTRAINT `fk_usuario_categoria`
        FOREIGN KEY (`categoria_id`) REFERENCES `categoria` (`codigo_categoria`)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT `fk_usuario_empresa`
        FOREIGN KEY (`empresa_organizacao_id`) REFERENCES `empresas` (`id_empresa`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4 - CLIENTES
-- CPF e CNPJ sao NULLABLE: exatamente um deve ser informado.
CREATE TABLE `clientes` (
    `id_cliente` BIGINT NOT NULL AUTO_INCREMENT,
    `nome_completo` VARCHAR(255) NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `telefone` VARCHAR(255) NOT NULL,
    `cpf` VARCHAR(255) NULL,
    `cnpj` VARCHAR(255) NULL,
    `usuario_responsavel_id` BIGINT NOT NULL,
    `empresa_organizacao_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_cliente`),
    UNIQUE KEY `uk_cliente_cpf` (`cpf`),
    UNIQUE KEY `uk_cliente_cnpj` (`cnpj`),
    KEY `idx_cliente_responsavel` (`usuario_responsavel_id`),
    KEY `idx_cliente_empresa` (`empresa_organizacao_id`),
    CONSTRAINT `ck_cliente_cpf_ou_cnpj` CHECK (
        (`cpf` IS NOT NULL AND `cnpj` IS NULL) OR
        (`cpf` IS NULL AND `cnpj` IS NOT NULL)
    ),
    CONSTRAINT `fk_cliente_usuario`
        FOREIGN KEY (`usuario_responsavel_id`) REFERENCES `usuarios` (`id_usuario`)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT `fk_cliente_empresa`
        FOREIGN KEY (`empresa_organizacao_id`) REFERENCES `empresas` (`id_empresa`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 5 - PROCESSOS
CREATE TABLE `processos_juridicos` (
    `id_processo` BIGINT NOT NULL AUTO_INCREMENT,
    `numero_processo` VARCHAR(255) NOT NULL,
    `vara` VARCHAR(255) NOT NULL,
    `comarca` VARCHAR(255) NOT NULL,
    `tribunal` VARCHAR(255) NOT NULL,
    `instancia` VARCHAR(255) NOT NULL,
    `segredo_justica` TINYINT(1) NOT NULL DEFAULT 0,
    `data_abertura` DATE NOT NULL,
    `data_encerramento` DATE NULL,
    `prazo_processual` DATE NULL,
    `cliente_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_processo`),
    UNIQUE KEY `uk_processo_numero` (`numero_processo`),
    KEY `idx_processo_cliente` (`cliente_id`),
    CONSTRAINT `fk_processo_cliente`
        FOREIGN KEY (`cliente_id`) REFERENCES `clientes` (`id_cliente`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 6 - CLASSIFICACAO 1:1 POR PROCESSO
CREATE TABLE `classificacoes_processo` (
    `id_classificacao` BIGINT NOT NULL AUTO_INCREMENT,
    `status` ENUM('EM_ANDAMENTO', 'SUSPENSO', 'ENCERRADO', 'AGUARDANDO_DECISAO') NOT NULL,
    `area_direito` VARCHAR(255) NOT NULL,
    `tipo_acao` VARCHAR(255) NOT NULL,
    `fase_processual` VARCHAR(255) NOT NULL,
    `descricao_objeto` VARCHAR(255) NOT NULL,
    `processo_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_classificacao`),
    UNIQUE KEY `uk_classificacao_processo` (`processo_id`),
    CONSTRAINT `fk_classificacao_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 7 - PARTES ENVOLVIDAS
CREATE TABLE `partes_envolvidas` (
    `id_parte` BIGINT NOT NULL AUTO_INCREMENT,
    `posicao_cliente` VARCHAR(255) NOT NULL,
    `parte_contraria` VARCHAR(255) NOT NULL,
    `advogado_contrario` VARCHAR(255) NOT NULL,
    `juiz_responsavel` VARCHAR(255) NOT NULL,
    `processo_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_parte`),
    KEY `idx_parte_processo` (`processo_id`),
    CONSTRAINT `fk_parte_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 8 - CATEGORIAS DE DOCUMENTOS
CREATE TABLE `categorias_documento` (
    `codigo_categoria_documento` BIGINT NOT NULL AUTO_INCREMENT,
    `descricao` VARCHAR(255) NOT NULL,
    `prazo_maximo_utilizacao` INT NOT NULL,
    `valor_taxa_diaria_multa` DECIMAL(38,2) NOT NULL DEFAULT 0.00,
    PRIMARY KEY (`codigo_categoria_documento`),
    UNIQUE KEY `uk_categoria_documento_descricao` (`descricao`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 9 - DOCUMENTOS E MINUTAS
CREATE TABLE `documentos_juridicos` (
    `id_documento` BIGINT NOT NULL AUTO_INCREMENT,
    `nome` VARCHAR(255) NOT NULL,
    `data_cadastro` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `conteudo` LONGTEXT NULL,
    `arquivo` VARCHAR(255) NULL,
    `tipo_arquivo` VARCHAR(255) NULL,
    `tamanho_arquivo` BIGINT NULL,
    `processo_id` BIGINT NOT NULL,
    `categoria_documento_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_documento`),
    KEY `idx_documento_processo` (`processo_id`),
    KEY `idx_documento_categoria` (`categoria_documento_id`),
    CONSTRAINT `fk_documento_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT `fk_documento_categoria`
        FOREIGN KEY (`categoria_documento_id`) REFERENCES `categorias_documento` (`codigo_categoria_documento`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 10 - COLABORADORES
CREATE TABLE `colaboradores` (
    `id_colaborador` BIGINT NOT NULL AUTO_INCREMENT,
    `nome_completo` VARCHAR(255) NOT NULL,
    `endereco` VARCHAR(255) NOT NULL,
    `cidade` VARCHAR(255) NOT NULL,
    `estado` VARCHAR(255) NOT NULL,
    `telefone` VARCHAR(255) NOT NULL,
    `data_nascimento` DATE NOT NULL,
    `empresa_organizacao_id` BIGINT NULL,
    PRIMARY KEY (`id_colaborador`),
    KEY `idx_colaborador_empresa` (`empresa_organizacao_id`),
    CONSTRAINT `fk_colaborador_empresa`
        FOREIGN KEY (`empresa_organizacao_id`) REFERENCES `empresas` (`id_empresa`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 11 - TAREFAS E PRAZOS
CREATE TABLE `tarefas` (
    `id_tarefa` BIGINT NOT NULL AUTO_INCREMENT,
    `data_atribuicao` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `prazo` DATETIME(6) NOT NULL,
    `tipo_tarefa` VARCHAR(255) NOT NULL,
    `descricao` VARCHAR(1000) NULL,
    `status` ENUM('PENDENTE', 'EM_ANDAMENTO', 'CONCLUIDA', 'ATRASADA') NOT NULL,
    `prioridade` ENUM('BAIXA', 'MEDIA', 'ALTA', 'URGENTE') NULL,
    `processo_id` BIGINT NOT NULL,
    `usuario_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_tarefa`),
    KEY `idx_tarefa_processo` (`processo_id`),
    KEY `idx_tarefa_usuario` (`usuario_id`),
    KEY `idx_tarefa_prazo` (`prazo`),
    CONSTRAINT `fk_tarefa_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT `fk_tarefa_usuario`
        FOREIGN KEY (`usuario_id`) REFERENCES `usuarios` (`id_usuario`)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 12 - NOTIFICACOES
CREATE TABLE `notificacao` (
    `id_notificacao` BIGINT NOT NULL AUTO_INCREMENT,
    `mensagem` TEXT NOT NULL,
    `data_envio` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `canal` VARCHAR(255) NOT NULL,
    `status` ENUM('PENDENTE', 'ENVIADA', 'CANCELADA') NOT NULL,
    `lida` TINYINT(1) NOT NULL DEFAULT 0,
    `chave_alerta` VARCHAR(180) NULL,
    `tipo_referencia` VARCHAR(20) NULL,
    `referencia_id` BIGINT NULL,
    `etapa_alerta` VARCHAR(20) NULL,
    `usuario_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_notificacao`),
    UNIQUE KEY `uk_notificacao_chave_alerta` (`chave_alerta`),
    KEY `idx_notificacao_usuario_data` (`usuario_id`, `data_envio`),
    CONSTRAINT `fk_notificacao_usuario`
        FOREIGN KEY (`usuario_id`) REFERENCES `usuarios` (`id_usuario`)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 13 - MOVIMENTACOES PROCESSUAIS
CREATE TABLE `movimentacao_processual` (
    `id_movimentacao` BIGINT NOT NULL AUTO_INCREMENT,
    `data` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `descricao` VARCHAR(255) NOT NULL,
    `processo_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_movimentacao`),
    KEY `idx_movimentacao_processo` (`processo_id`),
    CONSTRAINT `fk_movimentacao_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 14 - ANALISES IA (entidade ainda existe no backend atual)
CREATE TABLE `ia` (
    `id_analise` BIGINT NOT NULL AUTO_INCREMENT,
    `previsao_tempo_julgamento` VARCHAR(255) NULL,
    `probabilidade_sucesso` DECIMAL(38,2) NULL,
    `nivel_confianca` DECIMAL(38,2) NULL,
    `sugestoes` VARCHAR(255) NOT NULL,
    `padroes_encontrados` VARCHAR(255) NOT NULL,
    `processo_id` BIGINT NOT NULL,
    PRIMARY KEY (`id_analise`),
    KEY `idx_ia_processo` (`processo_id`),
    CONSTRAINT `fk_ia_processo`
        FOREIGN KEY (`processo_id`) REFERENCES `processos_juridicos` (`id_processo`)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ========================================================================
-- DADOS INICIAIS (SEEDS)
-- Nao inserir usuarios com senha em texto puro. O endpoint /auth/cadastro
-- gera BCrypt, conta organizacional e vinculos corretos.
-- ========================================================================

INSERT INTO `categoria`
    (`descricao`, `nivel_acesso`, `limite_processos_simultaneos`,
     `permissao_visualizar`, `permissao_editar`, `permissao_excluir`)
VALUES
    ('Administrador Geral', 1, 100, 1, 1, 1),
    ('Advogado Sênior', 2, 50, 1, 1, 1),
    ('Advogado Júnior', 3, 20, 1, 1, 0),
    ('Estagiário', 4, 5, 1, 0, 0);

-- Mesmo conjunto do CategoriaDocumentoInitializer.java.
-- Esse initializer consulta descricao e nao duplicara os dados.
INSERT INTO `categorias_documento`
    (`descricao`, `prazo_maximo_utilizacao`, `valor_taxa_diaria_multa`)
VALUES
    ('Petição Inicial', 30, 0.00),
    ('Contestação', 30, 0.00),
    ('Procuração', 30, 0.00),
    ('Contrato', 30, 0.00),
    ('Recurso', 30, 0.00),
    ('Outros', 30, 0.00);

-- 15 a 18 - CHAT IA (V7.1, V7.2, V7.3; V7.4 sem migracao)
-- SQL/01_chat_historico.sql (fonte original)
-- Execute em VixLegenDB (ou no banco configurado em DB_NAME), após backup.
-- IDs dos titulares validados pelo Java; independente do tipo físico das tabelas legadas.
CREATE TABLE IF NOT EXISTS chat_ia_conversa (
    id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    usuario_id BIGINT NOT NULL,
    empresa_id BIGINT NOT NULL,
    titulo VARCHAR(120) NOT NULL DEFAULT 'Nova conversa',
    criada_em DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    atualizada_em DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    INDEX ix_chat_dono (usuario_id, empresa_id, atualizada_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS chat_ia_turno (
    id BIGINT NOT NULL AUTO_INCREMENT,
    conversa_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    pergunta TEXT NOT NULL,
    resposta_json LONGTEXT NOT NULL,
    em_memoria BOOLEAN NOT NULL DEFAULT TRUE,
    criada_em DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    INDEX ix_chat_turno (conversa_id, id),
    CONSTRAINT fk_chat_turno_conversa FOREIGN KEY (conversa_id)
        REFERENCES chat_ia_conversa(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- SQL/02_chat_anexo.sql (fonte original)
-- Execute no mesmo schema da V7.1. Um anexo ativo por conversa.
CREATE TABLE IF NOT EXISTS chat_ia_anexo (
  conversa_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  arquivo VARCHAR(240) NOT NULL,
  documento_json LONGTEXT NOT NULL,
  caracteres INT NOT NULL,
  trechos INT NOT NULL,
  criado_em DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (conversa_id), UNIQUE KEY uk_chat_anexo_id (id),
  CONSTRAINT fk_chat_anexo_conversa FOREIGN KEY (conversa_id)
    REFERENCES chat_ia_conversa(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- SQL/03_chat_processo.sql (fonte original)
-- Execute no schema da V7.2. Vínculo imutável; a autorização é reavaliada no Java.
-- Sem FK para processo: se for excluído, o vínculo permanece e bloqueia a leitura do histórico.
CREATE TABLE IF NOT EXISTS chat_ia_processo (
  conversa_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  processo_id BIGINT NOT NULL,
  PRIMARY KEY (conversa_id),
  CONSTRAINT fk_chat_processo_conversa FOREIGN KEY (conversa_id)
    REFERENCES chat_ia_conversa(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Verificacao final: esperado 18 tabelas em uma instalacao limpa.
SELECT DATABASE() AS banco_ativo;
SELECT COUNT(*) AS numero_de_tabelas FROM information_schema.tables WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE';
SELECT codigo_categoria, descricao, nivel_acesso FROM categoria ORDER BY codigo_categoria;
SELECT codigo_categoria_documento, descricao FROM categorias_documento ORDER BY codigo_categoria_documento;
SHOW CREATE TABLE `usuarios`;
SHOW CREATE TABLE `notificacao`;
