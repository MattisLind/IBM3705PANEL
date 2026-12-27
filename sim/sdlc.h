// Independent serial peer. The R5 transport uses 47 0F in place of
// the two wire FCS octets. Never pass that substitute into the scanner.
struct SerialPeer {
    Bytes bits, reply;
    unsigned index=0, frames=0, residues=0, turns=0;
    bool input_pending=false,entered=false,screen=false;
    unsigned lu=0;
    bool sending=false,activated=false,display=false;
    vector<pair<Bytes,Bytes>> script;
    unsigned turn=0, turnaround_bits=0;
    void load_turns(){
        auto data=read_file("build/tso20.turns");
        size_t pos=0;
        auto get=[&](){
            unsigned n=data.at(pos++);
            check(n && pos+n<=data.size(),"truncated 3274 turn");
            Bytes b(data.begin()+pos,data.begin()+pos+n);
            pos+=n;
            return b;
        };
        while(pos<data.size()){
            auto q=get();
            script.emplace_back(q,get());
        }
    }
    static unsigned fcs(const Bytes &data){
        unsigned crc=65535;
        for(auto byte:data) for(int i=0;i<8;i++){
            bool mix=(crc^byte)&1;
            crc>>=1;
            if(mix) crc^=0x8408;
            byte>>=1;
        }
        return crc^65535;
    }
    void encode(Bytes data){
        auto sum=fcs(data);
        data.push_back(sum&255);
        data.push_back(sum>>8);
        reply.clear();
        index=0;
        unsigned ones=0;
        auto flag=[&](){ for(int i=0;i<8;i++) reply.push_back((126>>i)&1); };
        flag();
        for(auto byte:data) for(int i=0;i<8;i++){
            bool bit=(byte>>i)&1;
            reply.push_back(bit);
            ones=bit?ones+1:0;
            if(ones==5){reply.push_back(0);ones=0;}
        }
        flag();
    }
    void exchange(bool external){
        // The NCP preload 003 precedes its opening flag by one mark.
        check(!bits.empty() && bits.front()==1,"missing SDLC SDF mark");
        bits.erase(bits.begin());
        const Bytes flag{0,1,1,1,1,1,1,0};
        check(bits.size()>=48 && equal(flag.begin(),flag.end(),bits.begin()) &&
              equal(flag.begin(),flag.end(),bits.end()-8),"SDLC flags");
        Bytes request;
        for(auto pos=bits.begin()+8; pos<bits.end();){
            auto end=search(pos,bits.end(),flag.begin(),flag.end());
            check(end!=bits.end(),"missing end flag");
            Bytes frame;
            unsigned n=0,ones=0;
            for(;pos<end;pos++){
                if(ones==5){check(!*pos,"stuff");ones=0;continue;}
                if(n%8==0) frame.push_back(0);
                frame.back()|=*pos<<(n++%8);
                ones=*pos?ones+1:0;
            }
            pos+=8;
            if(frame.empty()) continue;
            check(n%8==0 && n>=32 && ones!=5 && fcs(frame)==0x0f47,"bad SDLC");
            request.push_back(126);
            request.insert(request.end(),frame.begin(),frame.end()-2);
            request.insert(request.end(),{71,15,126});
        }
        bits.clear();
        cerr<<"SDLC tx "<<hex;
        for(auto v:request) cerr<<"0123456789abcdef"[v>>4]<<"0123456789abcdef"[v&15];
        cerr<<dec<<endl;
        // Fixture records are R5 transport octets from the early-peer capture.
        const Bytes act{126,193,0,47,0,0,0,0,1,107,128,0,17,1,1,5,0,0,0,0,1,71,15,126,
                        126,193,17,71,15,126};
        unsigned char ctl=!frames?0x93:activated?0x31+lu*32:0x11;
        Bytes response{0xc1,static_cast<unsigned char>(frames?ctl:0x73)};
        if(!script.empty() && (input_pending || entered)){
            entered=true;
            input_pending=false;
            if(turn<script.size() && request==script[turn].first){
                response=script[turn++].second;
                // Exercise the R5 split UNBIND/NOTIFY timing. The line
                // stays idle for 70 ms before this reply starts.
                if(turn==14) turnaround_bits=336;
            }else if(turn==14){
                // Extra RR after NOTIFY. i3274 N(R) wrapped at UNBIND.
                check(request==Bytes{126,193,49,71,15,126},"notify poll");
                response={193,17};
            }else{
                check(turn && script[turn-1].second.size()==2 &&
                      request==script[turn-1].first,"unexpected TSO exchange");
                response=script[turn-1].second;
            }
        }else if(input_pending){
            check(request==Bytes{126,193,81,71,15,126},"expected input poll");
            response={193,84,46,0,0,2,0,1,3,128,32,125,64,64};
            entered=true;
            input_pending=false;
        }else if(entered && request.size()>6){
            check(request==read_file("build/screen.req"),"screen request");
            response={193,150,46,0,0,2,0,1,131,128,0};
            screen=true;
        }else if(entered){
            check(request==Bytes{126,193,static_cast<unsigned char>(screen?145:113),71,15,126},"terminal poll");
            response[1]=screen?145:81;
        }else if(request==act && !activated && frames){
            activated=true;
            response={193,48,47,0,0,0,0,1,235,128,0,17,17,64,64,64,64,64,64,64,64,0,0,7,1,0,0,0,0,0,0};
        }else if(activated && lu<2 && request.size()>6){
            check(request==Bytes{126,193,static_cast<unsigned char>(34+34*lu),47,0,static_cast<unsigned char>(2+lu),0,0,1,107,128,0,13,1,1,71,15,126,126,193,ctl,71,15,126},"ACTLU");
            response={193,static_cast<unsigned char>(82+34*lu),47,0,0,static_cast<unsigned char>(2+lu),0,1,235,128,0,13,1,1,0,133,0,0,0,12,14,1,0,1,0,0,0};
            if(display) response.at(21)=3;
            response.insert(response.end(),8,64);
            ++lu;
        }else check(request==Bytes{126,193,ctl,71,15,126},"unexpected SDLC request");
        if(external){
            cout.put(2).put(char(request.size()));
            for(auto b:request) cout.put(char(b));
            if(!script.empty()) cout.put(char(response.size()));
            cout.flush();
            check(cin.get()==int(response.size()),"3274 response length");
            for(auto &b:response){
                int v=cin.get();
                check(v!=EOF && v==b,"3274 response");
                b=v;
            }
        }
        // The SDT and SSCP screen acknowledgements share one turnaround.
        // Generate a separate wire FCS for each R5 envelope.
        if(!script.empty() && response.size()==27){
            check(Bytes(response.begin()+12,response.begin()+16)==Bytes{71,15,126,126},
                  "dual reply delimiter");
            encode(Bytes(response.begin(),response.begin()+12));
            auto first=reply;
            encode(Bytes(response.begin()+16,response.end()));
            reply.insert(reply.begin(),first.begin(),first.end());
        }else encode(response);
        ++frames;
    }
    void step(Vipl &d,unsigned elapsed,bool external,bool station_act){
        d.line20_cts=d.line20_rts && ++turns>500;
        if(!d.line20_rts) turns=0;
        d.line20_bit_tick=elapsed%(station_act?5208:2604)==0;
        if(sending && !d.line20_rts){
            check(index==reply.size(),"unfinished receive");
            exchange(external);
            turns=0;
        }
        sending=d.line20_rts;
        d.line20_rx_tick=!sending && d.line20_bit_tick && index<reply.size();
        if(d.line20_rx_tick && turnaround_bits){
            --turnaround_bits;
            d.line20_rx_tick=0;
        }
        if(d.line20_rx_tick) d.line20_rx=reply[index++];
        d.eval();
        if(d.line20_tx_valid){
            check(d.line20_cts && bits.size()<1024,"transmit without CTS or overlength");
            bits.push_back(d.line20_tx);
        }
        if(d.io_req && !d.io_write && d.port_no==0x7c && d.io_in==0xf0b8) ++residues;
    }
};
