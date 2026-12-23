import json, os, secrets, socket, subprocess, sys
with socket.socket() as sock:
    sock.bind(('127.0.0.1',0))
    sock.listen()
    sock.settimeout(12)
    token=secrets.token_hex(32)
    env=dict(os.environ,PLOTIK_PORT=str(sock.getsockname()[1]),PLOTIK_SESSION=token)
    proc=subprocess.Popen([sys.argv[1],'--headless','--path','game','--','--stride'],env=env)
    try:
        conn,_=sock.accept()
        conn.settimeout(8)
        f=conn.makefile('rb')
        assert json.loads(f.readline())['token']==token
        def tx(**msg): conn.sendall(json.dumps(msg).encode()+b'\n')
        def rx(pred):
            for _ in range(100):
                msg=json.loads(f.readline())
                if pred(msg): return msg
            raise RuntimeError(msg.get('notice'))
        tx(start="solo",slot=4,seed=72)
        frame=rx(lambda x: 'isles' in x)
        assert len(frame['isles'])==20
        tx(act='craft',item='rod')
        tx(move=[0,1,0,False,False,False])
        frame=rx(lambda x:x.get('me',{}).get('z',0)<-0.8)
        assert frame['me']['bag']['rod']==24
        tx(quit=True)
        assert proc.wait(8)==0
        print('BRIDGE_OK')
    finally:
        if proc.poll() is None: proc.kill()
