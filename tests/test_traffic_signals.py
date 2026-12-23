"""Check the offset convention, analytical reference, and progression measures."""

import unittest
import numpy as np

from traffic_signals import (TAU, exact_pair, green_starts, probe_metrics,
                             rates, road_parameters, signal_state, solve, theory, wrap)


class TrafficSignalTests(unittest.TestCase):
    def test_travel_time_and_downstream_offset_sign(self):
        omega, travel, cycle, phi = road_parameters()
        self.assertAlmostEqual(travel, 30)
        self.assertAlmostEqual(cycle, 60)
        self.assertAlmostEqual(phi, np.pi)
        time = np.linspace(0, 180, 901)
        theta = exact_pair(time, omega, 0, np.array([0., -phi]), phi)
        np.testing.assert_allclose(green_starts(time, theta[:, 1]), [30, 90, 150])
        # A departs during [0,24); after 30 seconds B has the same green phase.
        np.testing.assert_allclose(wrap(theta[150:, 1] - theta[:-150, 0]), 0, atol=1e-13)

    def test_coupling_preserves_mean_clock_rate(self):
        omega, _, _, phi = road_parameters((66, 60))
        for state in ([0., 1.], [20., -30.]):
            self.assertAlmostEqual(rates(state, omega, .02, phi).mean(), omega.mean())

    def test_equal_cycles_converge_to_travel_offset(self):
        omega, _, _, phi = road_parameters()
        time = np.linspace(0, 1200, 6001)
        theta = solve(time, omega, .04, [0, 1.8-phi], phi)
        self.assertLess(abs(wrap(theta[-1, 1]-theta[-1, 0]+phi)), 1e-10)
        # With a half-cycle offset the usual in-phase order parameter is zero.
        self.assertLess(abs(np.exp(1j * theta[-1]).mean()), 1e-10)

    def test_mismatch_locking_threshold_and_bias(self):
        omega, _, cycle, phi = road_parameters((66, 60))
        critical = omega[1]-omega[0]
        self.assertEqual(theory(omega, critical/2, phi)['regime'], 'drifting')
        self.assertEqual(theory(omega, critical, phi)['regime'], 'boundary')
        result = theory(omega, .02, phi)
        self.assertEqual(result['regime'], 'locked')
        self.assertAlmostEqual(cycle, 2/(1/66+1/60))
        time = np.linspace(0, 1800, 9001)
        theta = solve(time, omega, .02, [0, 1.8-phi], phi)
        self.assertAlmostEqual(theta[-1,1]-theta[-1,0]+phi, result['stable_error_rad'], places=9)
        self.assertLess(result['stable_offset_seconds'], 30)
        reversed_omega = omega[::-1]
        self.assertLess(theory(reversed_omega, .02, phi)['stable_error_rad'], 0)

    def test_exact_solution_satisfies_ode(self):
        for cycles in [(60, 60), (66, 60)]:
            omega, _, _, phi = road_parameters(cycles)
            initial = np.array([0., 1.8-phi])
            for t in [1., 30., 100.]:
                h = 1e-3
                grid = np.array([0., t-h, t, t+h])
                exact = exact_pair(grid, omega, .02, initial, phi)
                slope = (exact[-1]-exact[-3])/(2*h)
                np.testing.assert_allclose(slope, rates(exact[-2], omega, .02, phi), atol=2e-10)

    def test_numerical_convergence_orders(self):
        omega, _, _, phi = road_parameters((66, 60))
        initial = np.array([0., 1.8-phi])
        errors = {}
        for method in ['euler', 'rk4']:
            errors[method] = []
            for h in [2., 1., .5]:
                time = np.linspace(0, 120, round(120/h)+1)
                reference = exact_pair(time, omega, .02, initial, phi)
                errors[method].append(np.max(np.abs(solve(time, omega, .02, initial, phi, method)-reference)))
        self.assertGreater(errors['euler'][-2]/errors['euler'][-1], 1.9)
        self.assertGreater(errors['rk4'][-2]/errors['rk4'][-1], 14)

    def test_green_arrivals_distinguish_simultaneous_from_progressive_timing(self):
        omega, travel, _, phi = road_parameters()
        time = np.linspace(0, 1200, 6001)
        together = exact_pair(time, omega, 0, np.zeros(2), phi)
        staggered = exact_pair(time, omega, 0, np.array([0., -phi]), phi)
        baseline = probe_metrics(time, together, travel)
        coordinated = probe_metrics(time, staggered, travel)
        self.assertEqual(baseline['green_arrival_fraction'], 0)
        self.assertEqual(coordinated['green_arrival_fraction'], 1)
        self.assertEqual(coordinated['mean_wait_seconds'], 0)
        self.assertGreater(baseline['mean_wait_seconds'], 0)

    def test_phase_windows_and_censored_waits(self):
        phases = TAU*np.array([0, .399, .4, .449, .45, .482, .484, .99, 1])
        self.assertEqual(signal_state(phases).tolist(),
                         ['green','green','yellow','yellow','all-red','all-red','red','red','green'])
        time = np.linspace(0, 50, 251)
        omega, travel, _, phi = road_parameters()
        theta = exact_pair(time, omega, 0, np.zeros(2), phi)
        result = probe_metrics(time, theta, travel, warmup=0)
        self.assertEqual(result['completed_wait_samples'], 0)
        self.assertGreater(result['censored_wait_samples'], 0)
        self.assertIsNone(result['mean_wait_seconds'])

    def test_invalid_physical_inputs_and_reference_domain(self):
        for kwargs in [dict(cycles=(0, 60)), dict(cycles=(60,)), dict(speed=0), dict(distance=-1)]:
            with self.assertRaises(ValueError):
                road_parameters(**kwargs)
        omega, _, _, phi = road_parameters()
        with self.assertRaises(ValueError):
            solve([0, 1, 3], omega, .02, [0, 0], phi)
        with self.assertRaises(ValueError):
            solve([0, 1], omega, 1, [0, 0], phi)
        unequal, _, _, phi = road_parameters((66, 60))
        with self.assertRaises(ValueError):
            exact_pair([0, 1], unequal, .005, np.array([0, 1.8-phi]), phi)


if __name__ == '__main__':
    unittest.main()
