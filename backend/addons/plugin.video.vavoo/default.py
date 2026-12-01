# -*- coding: utf-8 -*-
"""VAVOO.TO - eigenstaendiges Kodi-Addon (Live-TV-Bereich).

Dispatcher fuer den Live-TV-Bereich des Vavoo-Addons. Die Vavoo-Logik
Senderliste und Stream liegt in den Ressourcen des xStream-Addon-Pakets
(resources.lib.vavoo) und wird hier als eigenstaendiger Addon-Knoten
adressiert, damit die Vavoo-Integration unabhaengig von der xStream-Addon-ID
im Backend fuehrt werden kann.
"""


def main():
    from resources.lib.handler.parameterHandler import ParameterHandler
    from resources.lib.vavoo import vavoo as vavootv

    params = ParameterHandler()
    sFunction = params.getValue('function') or 'load'
    if not isinstance(sFunction, str) or not sFunction:
        sFunction = 'load'
    vavootv.dispatch(sFunction, params)


if __name__ == "__main__":
    main()
