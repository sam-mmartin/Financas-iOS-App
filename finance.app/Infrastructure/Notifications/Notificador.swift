//
//  Notificador.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import UserNotifications
import OSLog

@MainActor
enum Notificador {
    private static let prefixo = "despesa-"
    
    static func pedirPermissao() async {
        #if os(iOS)
        let central = UNUserNotificationCenter.current()
        
        guard await central.notificationSettings()
            .authorizationStatus == .notDetermined else {
            return
        }
        
        do {
            _ = try await central.requestAuthorization(options: [.alert, .sound])
        } catch {
            Logger.avisos.error("Pedido de permissão falhou: \(error, privacy: .public)")
        }
        #endif
    }
    
    static func permissaoNegada() async -> Bool {
        await UNUserNotificationCenter.current()
            .notificationSettings()
            .authorizationStatus == .denied
    }
    
    static func sincronizar(contexto: ModelContext, agora: Date = .now, central: any CentralDeAvisos = CentralDoSistema()) async {
        guard await central.autorizada() else {
            return
        }
        
        let avisos: [Lembretes.Aviso]
        
        do {
            avisos = try desejados(em: contexto, agora: agora)
        } catch {
            Logger.avisos.error("Não deu para montar os avisos: \(error, privacy: .public)")
            return
        }
        
        let diferenca = Lembretes.diferenca(agendados: await central.agendados(),
                                            desejados: avisos)
        
        if !diferenca.remover.isEmpty {
            central.remover(diferenca.remover)
        }
        
        for aviso in diferenca.agendar {
            do {
                try await central.agendar(aviso)
            } catch {
                Logger.avisos.error("Aviso \(aviso.id, privacy: .public) não foi agendado: \(error, privacy: .public)")
            }
        }
    }
    
    /// O que já está agendado, lido de volta. Só os avisos do app (pelo prefixo).
    static func avisoAgendado(_ pedido: UNNotificationRequest, calendario: Calendar = .current) -> Lembretes.Aviso? {
        guard pedido.identifier.hasPrefix(prefixo) else {
            return nil
        }
        
        let gatilho = pedido.trigger as? UNCalendarNotificationTrigger
        
        return Lembretes.Aviso(
            id: pedido.identifier,
            titulo: pedido.content.title,
            corpo: pedido.content.body,
            quando: gatilho.flatMap {
                calendario.date(from: $0.dateComponents)
            } ?? .distantPast)
    }
    
    static func pendentes(em contexto: ModelContext, agora: Date, limite: Int = Lembretes.limite) throws -> [Lembretes.Pendente] {
        // Sem `??`: com ele, o SQLite só aproveitava a parte `dataPagamento` do índice
        // [dataPagamento, lembrete]. Conferido pelo SQL (-com.apple.CoreData.SQLDebug 1).
        var descritor = FetchDescriptor<Despesa>(predicate: #Predicate {
            $0.dataPagamento == nil && $0.lembrete != nil && $0.lembrete! > agora
        }, sortBy: [SortDescriptor(\.lembrete)])
        
        descritor.fetchLimit = limite
        
        let itens = try contexto.fetch(descritor).compactMap { despesa in
            despesa.lembrete.map {
                Lembretes.Pendente(id: despesa.id.uuidString,
                                   descricao: despesa.descricao,
                                   valor: despesa.valor,
                                   vencimento: despesa.data,
                                   lembrete: $0)
            }
        }
        
        return Lembretes.agenda(itens,
                                agora: agora,
                                limite: limite)
    }
    
    static func corpo(vencimento: Date, valor: Decimal, locale: Locale = .current, fuso: TimeZone = .current) -> String {
        let data = vencimento.formatted(Date.FormatStyle(locale: locale,
                                                         timeZone: fuso)
            .day()
            .month(.wide))
        
        let quantia = valor.formatted(.reais(locale: locale))
        
        return "Vence em \(data) • \(quantia)"
    }
    
    // MARK: - Avisos
    
    /// O aviso que a despesa pede, com o horário cortado no minuto, como o gatilho guarda.
    static func aviso(de pendente: Lembretes.Pendente, calendario: Calendar = .current, locale: Locale = .current) -> Lembretes.Aviso {
        Lembretes.Aviso(id: prefixo + pendente.id,
                        titulo: pendente.descricao,
                        corpo: corpo(vencimento: pendente.vencimento,
                                     valor: pendente.valor,
                                     locale: locale,
                                     fuso: calendario.timeZone),
                        quando: calendario.dateInterval(of: .minute, for: pendente.lembrete)?.start
                        ?? pendente.lembrete)
    }
    
    static func pedido(para aviso: Lembretes.Aviso, calendario: Calendar = .current) -> UNNotificationRequest {
        let conteudo = UNMutableNotificationContent()
        conteudo.title = aviso.titulo
        conteudo.body = aviso.corpo
        conteudo.sound = .default
        
        let quando = calendario.dateComponents([.year, .month, .day, .hour, .minute],
                                               from: aviso.quando)
        
        return UNNotificationRequest(identifier: aviso.id,
                                     content: conteudo,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: quando,
                                                                            repeats: false))
    }
    
    /// Os avisos das despesas a pagar, os mais próximos primeiro, dentro do limite do iOS.
    static func desejados(em contexto: ModelContext, agora: Date, limite: Int = Lembretes.limite) throws -> [Lembretes.Aviso] {
        try pendentes(em: contexto, agora: agora, limite: limite).map {
            aviso(de: $0)
        }
    }
}
