// 3705-II Volume III, pages 95 and 96. Service rail connectivity.
// Rails are caller-supplied symbols. No analog voltage levels are implied.
module dy001 (
    input wire bias, ground, minus_4v,
    output wire w118,
    output wire w223, w227, w230, w234, w237, w238, w239, w240, w241,
    output wire w244, w245, w246, w247, w248, w251, w252, w253, w254,
    output wire w255, w258, w259, w260, w261, w262, w265, w266, w267,
    output wire w268, w269, w272, w273, w274, w275, w276, w279, w280,
    output wire w281, w282, w283, w286, w287, w288, w289, w290, w302,
    output wire w303, w304, w305, w306, w309, w310, w311, w312, w313,
    output wire w316, w317, w318, w319, w320, w432, w439,
    output wire w425, w446, w453, w460, w467, w474, w481, w488, w504,
    output wire w511, w518, w611, w618, w625, w632, w639, w646, w653,
    output wire w660, w667, w674, w681
);
    assign w118 = bias;
    assign {w223, w227, w230, w234, w237, w238} = {6{ground}};
    assign {w239, w240, w241, w244, w245, w246} = {6{ground}};
    assign {w247, w248, w251, w252, w253, w254} = {6{ground}};
    assign {w255, w258, w259, w260, w261, w262} = {6{ground}};
    assign {w265, w266, w267, w268, w269, w272} = {6{ground}};
    assign {w273, w274, w275, w276, w279, w280} = {6{ground}};
    assign {w281, w282, w283, w286, w287, w288} = {6{ground}};
    assign {w289, w290, w302, w303, w304, w305} = {6{ground}};
    assign {w306, w309, w310, w311, w312, w313} = {6{ground}};
    assign {w316, w317, w318, w319, w320, w432} = {6{ground}};
    assign {w439} = {1{ground}};
    assign {w425, w446, w453, w460, w467, w474} = {6{minus_4v}};
    assign {w481, w488, w504, w511, w518, w611} = {6{minus_4v}};
    assign {w618, w625, w632, w639, w646, w653} = {6{minus_4v}};
    assign {w660, w667, w674, w681} = {4{minus_4v}};
endmodule
