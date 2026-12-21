//
//  CentralDeAvisos.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import UserNotifications

@MainActor
protocol CentralDeAvisos {
    func autorizada() async -> Bool
    func agendados() async -> [Lembretes.Aviso]
    func remover(_ ids: [String])
    func agendar(_ aviso: Lembretes.Aviso) async throws
}

@MainActor
struct CentralDoSistema: CentralDeAvisos {
    private let central = UNUserNotificationCenter.current()

    func autorizada() async -> Bool {
        let status = await central.notificationSettings().authorizationStatus

        return status == .authorized || status == .provisional
    }

    func agendados() async -> [Lembretes.Aviso] {
        await central.pendingNotificationRequests().compactMap {
            Notificador.avisoAgendado($0)
        }
    }

    func remover(_ ids: [String]) {
        central.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func agendar(_ aviso: Lembretes.Aviso) async throws {
        try await central.add(Notificador.pedido(para: aviso))
    }
}
