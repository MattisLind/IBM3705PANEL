"""Show payloads in the tcpdump Ethernet/IPv4 capture for the two CA1 sockets."""
import struct,sys
def packets(f):
    assert f.read(4)==bytes.fromhex('d4c3b2a1')
    assert struct.unpack('<I',f.read(20)[-4:])[0]==1
    while h:=f.read(16):
        sec,us,n,total=struct.unpack('<4I',h)
        assert n==total
        ip=f.read(n)[14:]
        tcp=ip[4*(ip[0]&15):int.from_bytes(ip[2:4],'big')]
        src,dst,seq=struct.unpack('!HHI',tcp[:8])
        yield src,dst,seq,tcp[4*(tcp[12]>>4):]
if __name__=='__main__':
    with open(sys.argv[1],'rb') as f:
        for a,b,seq,data in packets(f):
            if data: print(a,b,seq,data.hex())


def streams_for(root, r5, tags=False):
    import re
    ports=[int(re.search(rf"New {role} connection .*port : (\d+)",r5)[1]) for role in ("bus","tag")]
    assert ports[0]!=ports[1]
    streams={}
    with (root/"channel.pcap").open("rb") as f:
        for src,dst,seq,data in packets(f):
            stream=streams.setdefault((src,dst),{})
            for offset,b in enumerate(data):
                assert stream.setdefault(seq+offset,b)==b
    for port in ports:
        assert (port,37051) in streams and (37051,port) in streams
    def payload(src,dst):
        d=streams[src,dst]
        return bytes(d[i] for i in range(min(d),max(d)+1)) if d else b''
    bus=payload(ports[0],37051)
    reply=payload(37051,ports[0])
    if tags:
        return bus,reply,payload(ports[1],37051),payload(37051,ports[1])
    return bus,reply
