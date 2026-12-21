//
//  SincronizacaoDaNuvem.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData

/// Deixa este aparelho e o arquivo da nuvem com os mesmos dados.
///
/// Cada volta: baixar, juntar, gravar aqui, enviar. Se o outro aparelho gravar no
/// meio, o envio é recusado e a volta recomeça com o arquivo novo.
@MainActor
final class SincronizacaoDaNuvem {
    nonisolated struct Resultado: Equatable, Sendable {
        /// O que mudou neste aparelho: "3 novos, 1 alterado". `nil` se nada mudou.
        let recebido: String?
        /// Se este aparelho tinha algo novo para a nuvem.
        let enviou: Bool
        let conflitos: [Juncao.Conflito]
    }
    
    nonisolated enum Erro: Error, Equatable {
        case semCodigo
        case dadosInvalidos(String)
        case nuvemOcupada
        case formularioAberto
        case codigoInvalido
        case nuvemJaTemDados
        case nadaParaEnviar
    }
    
    static let doApp = SincronizacaoDaNuvem(arquivo: ArquivoDropbox.doApp,
                                            cofre: Chaveiro.doApp,
                                            base: .doApp,
                                            copias: .doApp,
                                            podeGravar: { !FormulariosAbertos.doApp.algum })
    
    private static let voltas = 5
    
    private let arquivo: any ArquivoNaNuvem
    private let cofre: any CofreDeSegredos
    private let base: BaseDaSincronizacao
    private let copias: CopiasDeSeguranca
    private let podeGravar: () -> Bool
    private var emAndamento: Task<Resultado, any Error>?
    
    init(arquivo: any ArquivoNaNuvem,
         cofre: any CofreDeSegredos,
         base: BaseDaSincronizacao,
         copias: CopiasDeSeguranca,
         podeGravar: @escaping () -> Bool = { true }) {
        self.arquivo = arquivo
        self.cofre = cofre
        self.base = base
        self.copias = copias
        self.podeGravar = podeGravar
    }
    
    // MARK: - Sincronizar
    
    /// Nunca duas ao mesmo tempo: a segunda poderia comparar um arquivo antigo com a
    /// base nova da primeira, e tomar por excluído o que acabou de ser enviado.
    /// Quem chama no meio de uma espera por ela e recebe o mesmo resultado.
    func sincronizar(_ contexto: ModelContext) async throws -> Resultado {
        if let emAndamento {
            return try await emAndamento.value
        }
        
        let tarefa = Task {
            defer { emAndamento = nil }
            return try await executar(contexto)
        }
        emAndamento = tarefa
        
        return try await tarefa.value
    }
    
    /// Espera a que estiver rodando. Para quem tem uma mudança que ela talvez não tenha
    /// visto, e precisa de outra depois.
    func aguardar() async {
        while let emAndamento {
            _ = try? await emAndamento.value
        }
    }
    
    private func executar(_ contexto: ModelContext) async throws -> Resultado {
        guard let chave = try chave() else {
            throw Erro.semCodigo
        }
        
        var inicio: Backup?
        var conflitos: [Juncao.Conflito] = []
        
        for _ in 1...Self.voltas {
            let versao = try await arquivo.baixar()
            let (daNuvem, daBase) = try await Self.abrir(versao, com: chave, base: base)
            
            // Daqui até gravar a base não há `await`. Nada mais roda no meio, então uma
            // despesa lançada enquanto a rede respondia já está em `local`, e nenhuma
            // entra entre a leitura e a gravação.
            let local = try Backup(de: contexto)
            try Self.conferir(local)
            inicio = inicio ?? local
            
            var copia = local
            
            if let daNuvem {
                let juncao = Juncao(base: daBase, local: local, nuvem: daNuvem)
                copia = juncao.copia
                conflitos += juncao.conflitos
                
                if !copia.mesmosDados(que: local) {
                    guard podeGravar() else {
                        throw Erro.formularioAberto
                    }
                    
                    // Um aparelho novo não tem o que guardar.
                    if !local.vazia {
                        try copias.guardar(local)
                    }
                    
                    try copia.aplicar(em: contexto)
                    // O desfazer guardado pode falar de um item que mudou ou saiu agora.
                    contexto.undoManager?.removeAllActions()
                }
                
                // A base é o que está na nuvem, e não o resultado: se o envio falhar, o
                // que só existe aqui continua sendo novidade na próxima vez.
                if daBase?.mesmosDados(que: daNuvem) != true {
                    try base.gravar(daNuvem)
                }
            }
            
            let mudancas = Backup.Diferenca(de: inicio ?? local, para: copia).texto
            
            if let daNuvem, copia.mesmosDados(que: daNuvem) {
                return Resultado(recebido: mudancas, enviou: false, conflitos: conflitos)
            }
            
            do {
                try await arquivo.enviar(try await Self.cifrar(copia, com: chave),
                                         sobre: versao?.revisao)
            } catch ErroDropbox.mudouNaNuvem {
                continue
            }
            
            try base.gravar(copia)
            
            return Resultado(recebido: mudancas, enviou: true, conflitos: conflitos)
        }
        
        throw Erro.nuvemOcupada
    }
    
    /// Um item que a validação recusa deixaria o arquivo ilegível no outro aparelho.
    private static func conferir(_ local: Backup) throws {
        do {
            try local.validar()
        } catch {
            throw Erro.dadosInvalidos(error.localizedDescription)
        }
    }
    
    // MARK: - Cópias de segurança
    
    func copiasGuardadas() -> [CopiasDeSeguranca.Copia] {
        copias.comData()
    }
    
    /// Deixa o banco como estava na cópia. A base não muda, então a próxima
    /// sincronização vê isto como uma edição, e leva ao outro aparelho.
    /// - Returns: o que mudou, ou `nil` se já estava igual.
    func restaurar(_ copia: CopiasDeSeguranca.Copia,
                   em contexto: ModelContext,
                   hoje: Date = .now,
                   calendario: Calendar = .current) async throws -> String? {
        await aguardar()
        
        // Daqui em diante não há `await`: nenhuma sincronização começa no meio.
        guard podeGravar() else {
            throw Erro.formularioAberto
        }
        
        let antiga = try Backup.decodificar(Data(contentsOf: copia.arquivo))
        let atual = try Backup(de: contexto)
        
        guard !antiga.mesmosDados(que: atual) else {
            return nil
        }
        
        // Para poder voltar atrás também da restauração.
        try copias.guardar(atual)
        let diferenca = try antiga.aplicar(em: contexto)
        contexto.undoManager?.removeAllActions()
        
        // Uma cópia de antes da virada do mês não tem os recorrentes do mês novo. A
        // junção guarda o mês gerado mais recente, então ninguém os criaria depois.
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: hoje, calendario: calendario)
        
        return diferenca.texto
    }
    
    // MARK: - Código
    
    func codigo() throws -> String? {
        try chave()?.codigo
    }
    
    /// No primeiro aparelho. Se já houver um arquivo na nuvem, ele é de outro código:
    /// um código novo não o abriria.
    func criarCodigo() async throws {
        guard try await arquivo.baixar() == nil else {
            throw Erro.nuvemJaTemDados
        }
        
        try trocar(para: ChaveDeSincronizacao())
    }
    
    /// Nos outros aparelhos. Só guarda o código depois de abrir o arquivo com ele.
    func usar(codigo: String) async throws {
        guard let nova = ChaveDeSincronizacao(codigo: codigo) else {
            throw Erro.codigoInvalido
        }
        
        await aguardar()
        
        if let versao = try await arquivo.baixar() {
            _ = try await Self.abrir(versao, com: nova, base: base)
        }
        
        try trocar(para: nova)
    }
    
    /// Quando o código se perdeu: os dados deste aparelho tomam o lugar do arquivo da
    /// nuvem, com um código novo.
    func substituirNuvem(com contexto: ModelContext) async throws {
        await aguardar()
        
        let nova = ChaveDeSincronizacao()
        let versao = try await arquivo.baixar()
        let local = try Backup(de: contexto)
        try Self.conferir(local)
        
        // Um aparelho novo, ainda vazio, não pode tomar o lugar de quem tem os dados.
        guard !local.vazia else {
            throw Erro.nadaParaEnviar
        }
        
        try await arquivo.enviar(try await Self.cifrar(local, com: nova), sobre: versao?.revisao)
        try trocar(para: nova)
        try base.gravar(local)
    }
    
    /// Sem a base, a próxima sincronização só soma, e não exclui nada.
    func esquecerBase() throws {
        try base.apagar()
    }
    
    private func chave() throws -> ChaveDeSincronizacao? {
        try cofre.ler(.chaveDeSincronizacao).flatMap { ChaveDeSincronizacao(segredo: $0) }
    }
    
    /// Outro código é outro arquivo: a base do antigo faria o que falta no novo parecer
    /// excluído.
    private func trocar(para nova: ChaveDeSincronizacao) throws {
        guard try chave() != nova else {
            return
        }
        
        try base.apagar()
        try cofre.guardar(nova.segredo, em: .chaveDeSincronizacao)
    }
    
    // MARK: - Fora do main thread
    
    @concurrent
    nonisolated private static func abrir(_ versao: VersaoNaNuvem?,
                                          com chave: ChaveDeSincronizacao,
                                          base: BaseDaSincronizacao) async throws -> (nuvem: Backup?, base: Backup?) {
        (try versao.map { try ArquivoSincronizado.abrir($0.dados, com: chave) }, base.ler())
    }
    
    @concurrent
    nonisolated private static func cifrar(_ copia: Backup,
                                           com chave: ChaveDeSincronizacao) async throws -> Data {
        try ArquivoSincronizado.cifrar(copia, com: chave)
    }
}

nonisolated extension SincronizacaoDaNuvem.Erro: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .semCodigo:
            "Falta o código de sincronização neste aparelho. Crie ou digite o código na tela Sincronização."
        case .dadosInvalidos(let motivo):
            "Nada foi sincronizado, porque um item deste aparelho precisa de correção. \(motivo)"
        case .nuvemOcupada:
            "O outro aparelho está sincronizando agora. Tente de novo em instantes."
        case .formularioAberto:
            "Há um formulário aberto. Feche-o e tente de novo."
        case .codigoInvalido:
            "O código está incompleto ou tem um erro de digitação."
        case .nuvemJaTemDados:
            "Já existe um arquivo de sincronização no Dropbox. Use o código do outro aparelho."
        case .nadaParaEnviar:
            "Este aparelho está vazio. Substitua o arquivo a partir do aparelho que tem os dados."
        }
    }
}
