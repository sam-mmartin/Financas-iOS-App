//
//  RascunhoRecorrencia.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData

struct RascunhoRecorrencia {
    var descricao: String
    var valor: Decimal?
    var forma: FormaPagamento
    var categoria: Categoria?
    var conta: Conta?
    var inicio: Date
    var temPrazo: Bool
    var total: Int
    
    /// Recorrência nova com início em mês passado: os lançamentos antes do mês
    /// atual já entram pagos. Começa ligada: quem cadastra algo em andamento
    /// costuma ter pago esses meses.
    var pagarMesesAnteriores = true
    
    /// Encerrada ao abrir o formulário: a data e o prazo não mudam mais,
    /// para não reativar uma dívida quitada.
    let encerrada: Bool
    /// A data mais antiga aceita para o primeiro lançamento.
    let inicioMinimo: Date
    private let ehNova: Bool
    private let ultimoGerado: Date?
    private let lancados: Int
    
    init(recorrencia: Recorrencia?, agora: Date = .now, calendario: Calendar = .current) {
        descricao = recorrencia?.descricao ?? ""
        valor = recorrencia?.valor
        forma = recorrencia?.formaPagamento ?? .pix
        categoria = recorrencia?.categoria
        conta = recorrencia?.conta
        inicio = recorrencia?.inicio ?? agora
        temPrazo = recorrencia?.fim != nil
        encerrada = recorrencia?.situacao(hoje: agora, calendario: calendario) == .encerrada
        ehNova = recorrencia == nil
        
        let totalAtual = recorrencia.flatMap { recorrencia in
            recorrencia.fim.map {
                AgendaRecorrencia.totalDeLancamentos(inicio: recorrencia.inicio,
                                                     fim: $0,
                                                     calendario: calendario)
            }
        }
        total = max(totalAtual ?? 12, 1)
        
        let limite = AgendaRecorrencia.inicioMaisAntigo(hoje: agora, calendario: calendario)
        inicioMinimo = min(limite, recorrencia?.inicio ?? limite)
        
        ultimoGerado = recorrencia?.ultimoMesGerado
        lancados = recorrencia.flatMap { recorrencia in
            recorrencia.ultimoMesGerado.map {
                max(AgendaRecorrencia.totalDeLancamentos(inicio: recorrencia.inicio,
                                                         fim: $0,
                                                         calendario: calendario), 0)
            }
        } ?? 0
    }
    
    var podeSalvar: Bool {
        Validacao.lancamento(descricao: descricao, valor: valor)
    }
    
    var valorComCasasDemais: Bool {
        Validacao.casasDemais(valor)
    }
    
    func diaDoMes(calendario: Calendar = .current) -> Int {
        calendario.component(.day, from: inicio)
    }
    
    func ultimoLancamento(calendario: Calendar = .current) -> Date {
        AgendaRecorrencia.fim(inicio: inicio,
                              totalDeLancamentos: lancamentosAPartirDoInicio(calendario: calendario),
                              calendario: calendario)
    }
    
    func rodapeDoInicio(calendario: Calendar = .current) -> String {
        if encerrada {
            return "Encerrada: a data não muda mais."
        }
        
        let regra = "O lançamento entra todo dia \(diaDoMes(calendario: calendario)), criado quando o mês começa."
        
        return ehNova
        ? regra + " Se a data for no passado, os meses até hoje entram ao salvar."
        : regra + " Mudar a data vale daqui para a frente: meses já lançados não são refeitos, e adiar o início pausa os lançamentos até lá."
    }
    
    // MARK: - Meses anteriores
    
    /// A opção só aparece na recorrência nova cujo primeiro lançamento é de um
    /// mês anterior ao atual.
    func temMesesAnteriores(hoje: Date = .now, calendario: Calendar = .current) -> Bool {
        ehNova && Mes(contendo: inicio, calendario: calendario).inicio
        < Mes(contendo: hoje, calendario: calendario).inicio
    }
    
    /// Quantos lançamentos caem antes do mês atual, respeitando o prazo e o limite
    /// de cinco anos, como a geração faz.
    func mesesAnteriores(hoje: Date = .now, calendario: Calendar = .current) -> Int {
        guard temMesesAnteriores(hoje: hoje, calendario: calendario) else {
            return 0
        }
        
        let atual = Mes(contendo: hoje, calendario: calendario)
        let maisAntigo = AgendaRecorrencia.inicioMaisAntigo(hoje: hoje, calendario: calendario)
        
        return AgendaRecorrencia
            .mesesPendentes(inicio: max(inicio, maisAntigo),
                            fim: temPrazo ? ultimoLancamento(calendario: calendario) : nil,
                            ultimoGerado: nil,
                            hoje: hoje,
                            calendario: calendario)
            .filter { $0.inicio < atual.inicio }
            .count
    }
    
    /// O que a geração recebe: a escolha da pessoa, mas só quando a opção aparece.
    /// Ligar e depois trazer o início para este mês não marca nada como pago.
    func pagaMesesAnteriores(hoje: Date = .now, calendario: Calendar = .current) -> Bool {
        pagarMesesAnteriores && mesesAnteriores(hoje: hoje, calendario: calendario) > 0
    }
    
    /// O rodapé da opção: diz quantos lançamentos ela afeta e como eles entram.
    func rodapeMesesAnteriores(hoje: Date = .now, calendario: Calendar = .current) -> String? {
        let quantidade = mesesAnteriores(hoje: hoje, calendario: calendario)
        
        guard quantidade > 0 else {
            return nil
        }
        
        if quantidade == 1 {
            return "1 lançamento antes deste mês entra " + (pagarMesesAnteriores ? "pago." : "a pagar.")
        }
        
        return "Os \(quantidade) lançamentos antes deste mês entram "
        + (pagarMesesAnteriores ? "pagos." : "a pagar.")
    }
    
    @discardableResult
    func salvar(editando recorrencia: Recorrencia?, em contexto: ModelContext, calendario: Calendar = .current) -> Recorrencia? {
        guard podeSalvar, let valor, let texto = Busca.termo(descricao) else {
            return nil
        }
        
        let dia = diaDoMes(calendario: calendario)
        let fim: Date? = temPrazo ? ultimoLancamento(calendario: calendario) : nil
        
        guard let recorrencia else {
            let nova = Recorrencia(descricao: texto,
                                   valor: valor,
                                   formaPagamento: forma,
                                   diaDoMes: dia,
                                   inicio: inicio,
                                   categoria: categoria)
            nova.conta = conta
            nova.fim = fim
            contexto.insert(nova)
            
            return nova
        }
        
        recorrencia.descricao = texto
        recorrencia.valor = valor
        recorrencia.formaPagamento = forma
        recorrencia.categoria = categoria
        recorrencia.conta = conta
        
        if !encerrada {
            recorrencia.inicio = inicio
            recorrencia.diaDoMes = dia
            recorrencia.fim = fim
        }
        
        return recorrencia
    }
    
    /// Com o início adiado para depois do último mês lançado, quantos lançamentos
    /// ainda faltam (o total do plano menos os que já saíram). `nil` quando o início
    /// não foi adiado ou nada foi lançado ainda.
    func faltamComInicioAdiado(calendario: Calendar = .current) -> Int? {
        guard let ultimoGerado,
              Mes(contendo: inicio, calendario: calendario).inicio
                > Mes(contendo: ultimoGerado, calendario: calendario).inicio else {
            return nil
        }
        
        return max(total - lancados, 1)
    }
    
    /// O rótulo do Stepper: o total do plano e, com o início adiado, o que falta,
    /// para bater com o "Último lançamento".
    func rotuloDoTotal(calendario: Calendar = .current) -> String {
        guard let faltam = faltamComInicioAdiado(calendario: calendario) else {
            return "\(total) lançamento(s)"
        }
        
        return "\(total) lançamento(s), faltam \(faltam)"
    }
    
    /// Início adiado para depois do último mês lançado: o total desconta o que já saiu.
    private func lancamentosAPartirDoInicio(calendario: Calendar) -> Int {
        faltamComInicioAdiado(calendario: calendario) ?? total
    }
}
