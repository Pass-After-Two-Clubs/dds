"""Check the C ABI shared between the Android and Emscripten builds."""
import ctypes
import sys
import unittest

LIBRARY_PATH = sys.argv.pop(1)
DEAL = b"N:QJ6.K652.J85.T98 873.J97.AT764.Q4 K5.T83.KQ9.A7652 AT942.AQ4.32.KJ3"
EXPECTED = [5, 8, 5, 8, 6, 6, 6, 6, 5, 7, 5, 7, 7, 5, 7, 5, 6, 6, 6, 6]


class TableAbiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.solve = ctypes.CDLL(LIBRARY_PATH).dds_web_calc_table
        cls.solve.argtypes = [ctypes.c_char_p, ctypes.POINTER(ctypes.c_int32)]
        cls.solve.restype = ctypes.c_int

    def test_table_strain_and_seat_order_across_calls(self):
        for _ in range(2):
            table = (ctypes.c_int32 * 20)()
            self.assertEqual(self.solve(DEAL, table), 1)
            self.assertEqual(list(table), EXPECTED)

    def test_null_input_leaves_result_buffer_untouched(self):
        table = (ctypes.c_int32 * 20)(*EXPECTED)
        self.assertNotEqual(self.solve(None, table), 1)
        self.assertEqual(list(table), EXPECTED)


if __name__ == "__main__":
    unittest.main()
