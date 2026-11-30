//
//  FlightTimeCalculatorTests.swift
//  FlightTimeCalculatorTests
//
//  Created by Gregory Boyd on 10/20/24.
//

import Testing
@testable import FlightTimeCalculator

struct FlightTimeCalculatorTests {

    @Test("Checks the flight time calculations")
    func flightTime() {
        let result = ThreePilotFlightCalc().calculateFlightTime(flightTime: 5.5)
        #expect(result.time1 == "1.9")
        #expect(result.time2 == "1.8")
        #expect(result.time3 == "1.8")
    }

    @Test("Zero flight time stays at zero")
    func zeroFlightTime() {
        let result = ThreePilotFlightCalc().calculateFlightTime(flightTime: 0)
        #expect(result.time1 == "0.0")
        #expect(result.time2 == "0.0")
        #expect(result.time3 == "0.0")
    }

    @Test("Pilot totals add back up to the original flight time")
    func pilotTotalsMatchFlightTime() {
        let result = ThreePilotFlightCalc().calculateFlightTime(flightTime: 1.1)
        let total = (Double(result.time1) ?? 0)
            + (Double(result.time2) ?? 0)
            + (Double(result.time3) ?? 0)
        #expect(abs(total - 1.1) < 0.001)
    }

    @Test("ViewModel starts with three zeroed pilots")
    @MainActor
    func viewModelDefaults() {
        let model = FlightTimesViewModel()
        #expect(model.pilotTimes.count == 3)
        #expect(model.pilotTimes.allSatisfy { $0.pic == "0.0" && $0.sic == "0.0" && $0.crew == "0.0" })
    }
}
