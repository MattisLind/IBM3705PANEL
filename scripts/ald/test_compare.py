"""Inject faults into copies of the generated traces. Leave the originals intact."""
import unittest
from copy import deepcopy

from compare import ALD, RTL, ROOT, compare, instructions, read_csv


class CompareTest(unittest.TestCase):
    def setUp(self):
        self.ald = instructions(read_csv(ROOT / 'memory.ald.csv'), ALD)
        self.rtl = instructions(read_csv(ROOT / 'memory.rtl.csv'), RTL)

    def test_injected_changes(self):
        # The second instruction is IC. Its I2 loads a byte from 02000.
        for key, value, field in (
            ('addr', '02002', 'I2.address'),
            ('before', 'ca00', 'I2.before'),
            ('cycle', '5', 'cycles'),
            ('OP', '0000', 'I2.OP'),
            ('C', '0', 'C'),
            ('Z', 'x', 'Z'),
            ('R6', '02001', 'R6'),
            ('R0', '10002', 'R0'),
        ):
            with self.subTest(field=key):
                mutant = deepcopy(self.rtl)
                mutant[1][1][key] = value
                first = compare('memory', self.ald, mutant)[0]
                self.assertEqual(first[:5], ('memory', 2, '0fffe', '6900', field))

    def test_store_corruption(self):
        self.rtl[2][1]['after'] = 'ca81'
        first = compare('memory', self.ald, self.rtl)[0]
        self.assertEqual(first, ('memory', 3, '10000', '6881', 'I2.after', 'ca80', 'ca81'))

    def test_missing_retirement(self):
        with self.assertRaisesRegex(ValueError, 'retirement count'):
            compare('memory', self.ald, self.rtl[:-1])

    def test_cycle_alignment_recovers(self):
        # A missing I2 must not cause unrelated differences in all later rows.
        self.rtl[1].pop()
        deltas = compare('memory', self.ald, self.rtl)
        self.assertIn(('memory', 2, '0fffe', '6900', 'cycles', 'I1/I2', 'I1'), deltas)
        self.assertTrue(all(d[1] == 2 for d in deltas))

    def test_bus_schedule(self):
        for side, field, value in (
            (self.ald, 'read_phases', 'e000'),
            (self.ald, 'write_phases', '0f00'),
            (self.rtl, 'read_edge', '0'),
            (self.rtl, 'write_edge', '3'),
            (self.rtl, 'be', '01'),
            (self.rtl, 'wd', '1234'),
        ):
            with self.subTest(field=field):
                row = side[2][1]
                old = row[field]
                row[field] = value
                self.assertTrue(compare('memory', self.ald, self.rtl))
                row[field] = old


if __name__ == '__main__':
    unittest.main()
